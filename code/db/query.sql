-- =====================================================================
-- 居家养老管理系统 统计查询脚本（query.sql）
-- 依赖：schema.sql、init.sql
-- 用途：对应第7章表7-1 的四项量化指标，供管理端“统计报表”与街道月度考核使用。
-- 说明：
--   1) 准时口径——签到时间落在预约时段内（时段为 30 分钟粒度，取自 E07.time_slot）；
--   2) 投诉率口径——投诉单数 ÷ 已完成工单数；
--   3) 核销周期——以服务日期近似结算单生成日期（E16 未单独设生成时间字段），
--      统计到补贴核销完成的天数；
--   4) 人员负荷——在办工单数（待派单/已派单/服务中）与近 30 天完成量、平均服务时长、平均评分。
-- =====================================================================

USE eldercare;

-- ---------------------------------------------------------------------
-- 查询 1：月度工单量与上门准时率（按服务项目）
-- ---------------------------------------------------------------------
SELECT DATE_FORMAT(wo.service_date, '%Y-%m')                       AS 月份,
       si.item_name                                                AS 服务项目,
       COUNT(*)                                                    AS 完成工单数,
       SUM(CASE WHEN TIME(ci.checkin_time)
                     BETWEEN CAST(SUBSTRING(wo.time_slot, 1, 5) AS TIME)
                         AND CAST(SUBSTRING(wo.time_slot, 7, 5) AS TIME)
                THEN 1 ELSE 0 END)                                 AS 准时工单数,
       ROUND(SUM(CASE WHEN TIME(ci.checkin_time)
                           BETWEEN CAST(SUBSTRING(wo.time_slot, 1, 5) AS TIME)
                               AND CAST(SUBSTRING(wo.time_slot, 7, 5) AS TIME)
                      THEN 1 ELSE 0 END) / COUNT(*) * 100, 2)       AS 准时率百分比
FROM work_order wo
         JOIN service_item si ON si.item_id = wo.item_id
         LEFT JOIN checkin ci ON ci.work_order_no = wo.work_order_no
WHERE wo.order_status = '已完成'
GROUP BY DATE_FORMAT(wo.service_date, '%Y-%m'), si.item_name
ORDER BY 月份 DESC, 服务项目;

-- ---------------------------------------------------------------------
-- 查询 2：月度投诉率（投诉单数 ÷ 已完成工单数）
-- ---------------------------------------------------------------------
SELECT t.月份,
       t.完成工单数,
       IFNULL(c.投诉单数, 0)                                        AS 投诉单数,
       ROUND(IFNULL(c.投诉单数, 0) / t.完成工单数 * 100, 2)          AS 投诉率百分比
FROM (SELECT DATE_FORMAT(service_date, '%Y-%m') AS 月份, COUNT(*) AS 完成工单数
      FROM work_order
      WHERE order_status = '已完成'
      GROUP BY DATE_FORMAT(service_date, '%Y-%m')) t
         LEFT JOIN (SELECT DATE_FORMAT(wo.service_date, '%Y-%m') AS 月份, COUNT(*) AS 投诉单数
                    FROM complaint c
                             JOIN work_order wo ON wo.work_order_no = c.work_order_no
                    GROUP BY DATE_FORMAT(wo.service_date, '%Y-%m')) c ON c.月份 = t.月份
ORDER BY t.月份 DESC;

-- ---------------------------------------------------------------------
-- 查询 3：补贴金额与核销周期（按补贴类型、按机构）
-- ---------------------------------------------------------------------
SELECT DATE_FORMAT(sb.verify_time, '%Y-%m')                        AS 核销月份,
       o.org_name                                                   AS 服务机构,
       sb.subsidy_type                                              AS 补贴类型,
       COUNT(*)                                                     AS 核销笔数,
       SUM(sb.subsidy_amount)                                       AS 补贴金额元,
       ROUND(SUM(sb.subsidy_amount) / 10000, 4)                     AS 补贴金额万元,
       ROUND(AVG(TIMESTAMPDIFF(DAY, wo.service_date, sb.verify_time)), 1) AS 平均核销周期天,
       SUM(CASE WHEN TIMESTAMPDIFF(DAY, wo.service_date, sb.verify_time) > 10 THEN 1 ELSE 0 END) AS 超10天笔数
FROM subsidy sb
         JOIN settlement s ON s.settlement_id = sb.settlement_id
         JOIN work_order wo ON wo.work_order_no = s.work_order_no
         JOIN org o ON o.org_id = s.org_id
WHERE sb.verify_status = '已核销'
GROUP BY DATE_FORMAT(sb.verify_time, '%Y-%m'), o.org_name, sb.subsidy_type
ORDER BY 核销月份 DESC, 补贴金额元 DESC;

-- ---------------------------------------------------------------------
-- 查询 4：服务人员负荷（在办工单、近 30 天完成量、平均服务时长、平均评分）
-- ---------------------------------------------------------------------
SELECT st.staff_id                                                   AS 人员编号,
       st.name                                                       AS 姓名,
       o.org_name                                                    AS 所属机构,
       st.duty_status                                                AS 在岗状态,
       IFNULL(w.在办工单数, 0)                                        AS 在办工单数,
       IFNULL(w.近30天完成数, 0)                                      AS 近30天完成数,
       IFNULL(ROUND(ci.平均服务时长, 0), 0)                            AS 平均服务时长分钟,
       IFNULL(ev.平均评分, 0)                                         AS 平均评分,
       st.credit_score                                               AS 信用分
FROM staff st
         JOIN org o ON o.org_id = st.org_id
         LEFT JOIN (SELECT d.staff_id,
                           SUM(CASE WHEN wo.order_status IN ('待派单', '已派单', '服务中') THEN 1 ELSE 0 END) AS 在办工单数,
                           SUM(CASE WHEN wo.order_status = '已完成'
                                         AND wo.service_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
                                    THEN 1 ELSE 0 END) AS 近30天完成数
                    FROM dispatch d
                             JOIN work_order wo ON wo.work_order_no = d.work_order_no
                    WHERE d.dispatch_status IN ('待确认', '已确认')
                    GROUP BY d.staff_id) w ON w.staff_id = st.staff_id
         LEFT JOIN (SELECT staff_id, AVG(service_minutes) AS 平均服务时长
                    FROM checkin
                    GROUP BY staff_id) ci ON ci.staff_id = st.staff_id
         LEFT JOIN (SELECT staff_id, ROUND(AVG(score), 2) AS 平均评分
                    FROM evaluation
                    GROUP BY staff_id) ev ON ev.staff_id = st.staff_id
ORDER BY 在办工单数 DESC, 近30天完成数 DESC;

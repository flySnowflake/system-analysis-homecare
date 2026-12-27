-- =====================================================================
-- 居家养老管理系统 数据库定义脚本（schema.sql）
-- 目标数据库：MySQL 8.0，字符集 utf8mb4
-- 依据：第5章 表5-2、图5-3（E01～E18 共 18 个实体，R01～R23 共 23 条联系）
-- 说明：
--   1) 主键统一用业务编号（VARCHAR），与第5章图5-3 的 PK 列一致；
--   2) 金额字段以“元”存储（DECIMAL(10,2)），报告与界面按 1 万元 = 10000 元折算，
--      与第5章 E16 的万元口径可无损互换；
--   3) 金额、时长等派生字段（补贴后价格、个人自付金额）由应用层计算后落库，
--      并用 CHECK 约束兜底，保证“补贴后价格 = 标准价格 × (1 - 补贴比例)”可核对。
-- =====================================================================

DROP DATABASE IF EXISTS eldercare;
CREATE DATABASE eldercare DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE eldercare;

-- ---------------------------------------------------------------------
-- E04 服务机构（先建，被 E03/E08/E14/E16/E18 引用）
-- 对应联系：R04 拥有（E04 1:N E03）、R08 承接（E04 1:N E16）等
-- ---------------------------------------------------------------------
CREATE TABLE org (
    org_id          VARCHAR(12)  NOT NULL                COMMENT '服务机构编号',
    org_name        VARCHAR(60)  NOT NULL                COMMENT '机构名称',
    uscc            VARCHAR(18)  NOT NULL                COMMENT '统一社会信用代码',
    contact         VARCHAR(30)  NOT NULL                COMMENT '联系人',
    phone           VARCHAR(20)  NOT NULL                COMMENT '联系电话',
    service_scope   VARCHAR(200) NOT NULL                COMMENT '服务范围（社区/街道，用于派单资格校验）',
    org_level       VARCHAR(10)  NOT NULL DEFAULT 'B'    COMMENT '机构等级（A/B/C）',
    credit_score    INT          NOT NULL DEFAULT 80     COMMENT '信用分（0～100）',
    org_status      VARCHAR(10)  NOT NULL DEFAULT '正常' COMMENT '机构状态：正常/暂停/退出',
    created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '建档时间',
    PRIMARY KEY (org_id),
    UNIQUE KEY uk_org_uscc (uscc),
    KEY idx_org_status (org_status)
) ENGINE = InnoDB COMMENT = 'E04 服务机构';

-- ---------------------------------------------------------------------
-- E01 老人
-- 对应联系：R01 拥有（E01 1:N E06）、R15 建档（E01 1:1 E11）等
-- ---------------------------------------------------------------------
CREATE TABLE elder (
    elder_id        VARCHAR(20)  NOT NULL                COMMENT '老人编号',
    name            VARCHAR(30)  NOT NULL                COMMENT '姓名',
    gender          CHAR(2)      NOT NULL                COMMENT '性别：男/女',
    birth_date      DATE         NOT NULL                COMMENT '出生日期',
    id_card         VARCHAR(18)  NOT NULL                COMMENT '身份证号（加密存储）',
    address         VARCHAR(200) NOT NULL                COMMENT '居住地址（签到围栏圆心）',
    emergency_contact VARCHAR(30) NOT NULL               COMMENT '紧急联系人',
    phone           VARCHAR(20)  NOT NULL                COMMENT '手机号',
    ability_level   VARCHAR(10)  NOT NULL DEFAULT '待评估' COMMENT '能力等级：能力完好/轻度失能/中度失能/重度失能（取最新已备案评估）',
    archive_status  VARCHAR(10)  NOT NULL DEFAULT '待备案' COMMENT '档案状态：待备案/已备案/已冻结',
    created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '建档时间',
    PRIMARY KEY (elder_id),
    UNIQUE KEY uk_elder_idcard (id_card),
    KEY idx_elder_phone (phone),
    KEY idx_elder_level (ability_level, archive_status)
) ENGINE = InnoDB COMMENT = 'E01 老人';

-- ---------------------------------------------------------------------
-- E02 家属（监护人）
-- 对应联系：R02 监护（E01 1:N E02）、R03 代办（E02 1:N E07）
-- ---------------------------------------------------------------------
CREATE TABLE guardian (
    guardian_id     VARCHAR(20)  NOT NULL                COMMENT '监护人编号',
    elder_id        VARCHAR(20)  NOT NULL                COMMENT '老人编号',
    name            VARCHAR(30)  NOT NULL                COMMENT '家属姓名',
    relation        VARCHAR(20)  NOT NULL                COMMENT '与老人关系',
    phone           VARCHAR(20)  NOT NULL                COMMENT '手机号',
    id_card         VARCHAR(18)  NOT NULL                COMMENT '身份证号（加密存储）',
    auth_doc_no     VARCHAR(40)  NOT NULL                COMMENT '授权书编号',
    auth_status     VARCHAR(10)  NOT NULL DEFAULT '待生效' COMMENT '授权状态：待生效/生效中/已过期/已撤销',
    auth_expire_date DATE        NOT NULL                COMMENT '授权有效期至',
    PRIMARY KEY (guardian_id),
    KEY idx_guardian_elder (elder_id),
    KEY idx_guardian_auth (auth_status, auth_expire_date),
    CONSTRAINT fk_guardian_elder FOREIGN KEY (elder_id) REFERENCES elder (elder_id)
) ENGINE = InnoDB COMMENT = 'E02 家属（监护人）';

-- ---------------------------------------------------------------------
-- E03 服务人员
-- 对应联系：R04 拥有（E04 1:N E03）、R10 上门（E03 1:N E09）
-- ---------------------------------------------------------------------
CREATE TABLE staff (
    staff_id        VARCHAR(20)  NOT NULL                COMMENT '服务人员编号',
    org_id          VARCHAR(12)  NOT NULL                COMMENT '所属机构编号',
    name            VARCHAR(30)  NOT NULL                COMMENT '姓名',
    phone           VARCHAR(20)  NOT NULL                COMMENT '手机号',
    id_card         VARCHAR(18)  NOT NULL                COMMENT '身份证号（加密存储）',
    cert_no         VARCHAR(40)  NOT NULL                COMMENT '资质证书号',
    cert_expire_date DATE        NOT NULL                COMMENT '资质有效期至',
    duty_status     VARCHAR(10)  NOT NULL DEFAULT '在岗' COMMENT '在岗状态：在岗/离岗',
    credit_score    INT          NOT NULL DEFAULT 80     COMMENT '信用分（评价联动增减）',
    PRIMARY KEY (staff_id),
    UNIQUE KEY uk_staff_cert (cert_no),
    KEY idx_staff_org (org_id, duty_status),
    CONSTRAINT fk_staff_org FOREIGN KEY (org_id) REFERENCES org (org_id)
) ENGINE = InnoDB COMMENT = 'E03 服务人员';

-- ---------------------------------------------------------------------
-- E05 服务项目
-- 对应联系：R06 选用（E05 1:N E07）
-- ---------------------------------------------------------------------
CREATE TABLE service_item (
    item_id         VARCHAR(12)  NOT NULL                COMMENT '服务项目编号',
    item_name       VARCHAR(40)  NOT NULL                COMMENT '项目名称',
    category        VARCHAR(20)  NOT NULL                COMMENT '服务类别：助浴/保洁/助餐/陪同就医/康复护理/精神慰藉',
    std_duration    INT          NOT NULL                COMMENT '标准时长（分钟）',
    std_price       DECIMAL(10,2) NOT NULL               COMMENT '标准价格（元）',
    subsidy_rate    DECIMAL(5,4) NOT NULL DEFAULT 0.5000 COMMENT '补贴比例（0～1）',
    subsidy_price   DECIMAL(10,2) GENERATED ALWAYS AS (ROUND(std_price * (1 - subsidy_rate), 2)) STORED
                                                          COMMENT '补贴后价格（元）＝标准价格×(1-补贴比例)',
    target_group    VARCHAR(50)  NOT NULL DEFAULT '不限' COMMENT '适用对象：不限/失能老人/中度以上失能等',
    item_status     VARCHAR(10)  NOT NULL DEFAULT '上架' COMMENT '项目状态：上架/下架',
    PRIMARY KEY (item_id),
    KEY idx_item_status (item_status, category)
) ENGINE = InnoDB COMMENT = 'E05 服务项目';

-- ---------------------------------------------------------------------
-- E06 能力评估
-- 对应联系：R01 拥有（E01 1:N E06）、R05 评估（E03 1:N E06）
-- ---------------------------------------------------------------------
CREATE TABLE assessment (
    assessment_id   VARCHAR(20)  NOT NULL                COMMENT '评估编号',
    elder_id        VARCHAR(20)  NOT NULL                COMMENT '老人编号',
    assessor_id     VARCHAR(20)  NOT NULL                COMMENT '评估员编号（服务人员兼任）',
    score           INT          NOT NULL                COMMENT '量表得分（0～6，可独立完成项计数）',
    ability_level   VARCHAR(10)  NOT NULL                COMMENT '能力等级',
    assess_date     DATE         NOT NULL                COMMENT '评估日期',
    review_status   VARCHAR(10)  NOT NULL DEFAULT '待复核' COMMENT '复核状态：待复核/已复核/退回',
    review_opinion  VARCHAR(200) NULL                     COMMENT '复核意见',
    filing_status   VARCHAR(10)  NOT NULL DEFAULT '待备案' COMMENT '备案状态：待备案/已备案/不予备案',
    PRIMARY KEY (assessment_id),
    KEY idx_assess_elder (elder_id, assess_date),
    KEY idx_assess_filing (filing_status),
    CONSTRAINT fk_assess_elder FOREIGN KEY (elder_id) REFERENCES elder (elder_id),
    CONSTRAINT fk_assess_assessor FOREIGN KEY (assessor_id) REFERENCES staff (staff_id),
    CONSTRAINT ck_assess_score CHECK (score BETWEEN 0 AND 6)
) ENGINE = InnoDB COMMENT = 'E06 能力评估';

-- ---------------------------------------------------------------------
-- E07 服务工单
-- 对应联系：R03 代办（E02 1:N E07）、R06 选用（E05 1:N E07）、R07 派工（E07 1:N E08）
-- 业务规则：同一老人同一服务日期同一时段仅 1 张有效工单（status <> '已取消'）
-- ---------------------------------------------------------------------
CREATE TABLE work_order (
    work_order_no   VARCHAR(24)  NOT NULL                COMMENT '服务工单号',
    elder_id        VARCHAR(20)  NOT NULL                COMMENT '老人编号',
    guardian_id     VARCHAR(20)  NULL                    COMMENT '下单监护人编号（老人自下单为空）',
    item_id         VARCHAR(12)  NOT NULL                COMMENT '服务项目编号',
    service_date    DATE         NOT NULL                COMMENT '服务日期',
    time_slot       VARCHAR(11)  NOT NULL                COMMENT '服务时段（30 分钟粒度，如 09:00-09:30）',
    address         VARCHAR(200) NOT NULL                COMMENT '服务地址',
    contact         VARCHAR(30)  NOT NULL                COMMENT '联系人',
    contact_phone   VARCHAR(20)  NOT NULL                COMMENT '联系电话',
    std_price       DECIMAL(10,2) NOT NULL               COMMENT '下单时标准价格（元，价格快照）',
    book_time       DATETIME     NOT NULL                COMMENT '预约时间',
    order_status    VARCHAR(10)  NOT NULL DEFAULT '待派单' COMMENT '工单状态：待派单/已派单/服务中/已完成/已取消',
    PRIMARY KEY (work_order_no),
    KEY idx_wo_elder_date (elder_id, service_date, time_slot),
    KEY idx_wo_status (order_status, service_date),
    CONSTRAINT fk_wo_elder FOREIGN KEY (elder_id) REFERENCES elder (elder_id),
    CONSTRAINT fk_wo_guardian FOREIGN KEY (guardian_id) REFERENCES guardian (guardian_id),
    CONSTRAINT fk_wo_item FOREIGN KEY (item_id) REFERENCES service_item (item_id),
    CONSTRAINT ck_wo_slot CHECK (time_slot LIKE '__:__-__:__')
) ENGINE = InnoDB COMMENT = 'E07 服务工单';

-- ---------------------------------------------------------------------
-- E08 派单记录
-- 对应联系：R07 派工（E07 1:N E08）、R09 指派（E03 1:N E08）
-- 业务规则：改派新增记录，原记录不覆盖；15 分钟未确认自动回退
-- ---------------------------------------------------------------------
CREATE TABLE dispatch (
    dispatch_id     VARCHAR(24)  NOT NULL                COMMENT '派单编号',
    work_order_no   VARCHAR(24)  NOT NULL                COMMENT '服务工单号',
    org_id          VARCHAR(12)  NOT NULL                COMMENT '服务机构编号',
    staff_id        VARCHAR(20)  NOT NULL                COMMENT '服务人员编号',
    dispatch_time   DATETIME     NOT NULL                COMMENT '派单时间',
    confirm_time    DATETIME     NULL                    COMMENT '确认时间（空表示待确认）',
    dispatch_status VARCHAR(10)  NOT NULL DEFAULT '待确认' COMMENT '派单状态：待确认/已确认/已改派/已取消',
    reassign_reason VARCHAR(100) NULL                    COMMENT '改派原因',
    supervisor      VARCHAR(30)  NULL                    COMMENT '主管确认人（改派或超时补派时填写）',
    PRIMARY KEY (dispatch_id),
    KEY idx_dispatch_wo (work_order_no, dispatch_time),
    KEY idx_dispatch_staff (staff_id, dispatch_status),
    CONSTRAINT fk_dispatch_wo FOREIGN KEY (work_order_no) REFERENCES work_order (work_order_no),
    CONSTRAINT fk_dispatch_org FOREIGN KEY (org_id) REFERENCES org (org_id),
    CONSTRAINT fk_dispatch_staff FOREIGN KEY (staff_id) REFERENCES staff (staff_id)
) ENGINE = InnoDB COMMENT = 'E08 派单记录';

-- ---------------------------------------------------------------------
-- E09 签到记录
-- 对应联系：R10 上门（E03 1:N E09）、R11 打卡（E07 1:1 E09）
-- 业务规则：以服务地址为圆心 300 米围栏判定，超围栏标记异常并可补签
-- ---------------------------------------------------------------------
CREATE TABLE checkin (
    checkin_id      VARCHAR(24)  NOT NULL                COMMENT '签到编号',
    work_order_no   VARCHAR(24)  NOT NULL                COMMENT '服务工单号',
    staff_id        VARCHAR(20)  NOT NULL                COMMENT '服务人员编号',
    checkin_time    DATETIME     NOT NULL                COMMENT '签到时间',
    checkin_location VARCHAR(100) NOT NULL               COMMENT '签到位置（经纬度或地址）',
    fence_distance  INT          NOT NULL DEFAULT 0      COMMENT '围栏距离（米）',
    checkout_time   DATETIME     NULL                    COMMENT '签退时间',
    service_minutes INT          NULL                    COMMENT '服务时长（分钟）',
    checkin_status  VARCHAR(10)  NOT NULL DEFAULT '正常' COMMENT '签到状态：正常/超围栏/补签',
    PRIMARY KEY (checkin_id),
    UNIQUE KEY uk_checkin_wo (work_order_no),
    KEY idx_checkin_staff (staff_id, checkin_time),
    CONSTRAINT fk_checkin_wo FOREIGN KEY (work_order_no) REFERENCES work_order (work_order_no),
    CONSTRAINT fk_checkin_staff FOREIGN KEY (staff_id) REFERENCES staff (staff_id)
) ENGINE = InnoDB COMMENT = 'E09 签到记录';

-- ---------------------------------------------------------------------
-- E10 服务记录
-- 对应联系：R12 记录（E09 1:1 E10）、R13 留痕（E07 1:1 E10）
-- ---------------------------------------------------------------------
CREATE TABLE service_record (
    record_id       VARCHAR(24)  NOT NULL                COMMENT '服务记录编号',
    work_order_no   VARCHAR(24)  NOT NULL                COMMENT '服务工单号',
    checkin_id      VARCHAR(24)  NOT NULL                COMMENT '签到编号',
    service_list    VARCHAR(200) NOT NULL                COMMENT '服务清单（逐项勾选）',
    service_content VARCHAR(500) NULL                    COMMENT '服务内容补充说明',
    actual_minutes  INT          NOT NULL                COMMENT '实际服务时长（分钟）',
    photo_before    VARCHAR(255) NOT NULL                COMMENT '服务前照片地址（含时间与工单水印）',
    photo_after     VARCHAR(255) NOT NULL                COMMENT '服务后照片地址',
    elder_sign      VARCHAR(50)  NULL                    COMMENT '老人签字（图片地址或姓名）',
    confirm_time    DATETIME     NULL                    COMMENT '老人/家属确认时间',
    record_status   VARCHAR(10)  NOT NULL DEFAULT '已提交' COMMENT '记录状态：草稿/已提交/已确认/退回补录',
    PRIMARY KEY (record_id),
    UNIQUE KEY uk_record_wo (work_order_no),
    UNIQUE KEY uk_record_checkin (checkin_id),
    CONSTRAINT fk_record_wo FOREIGN KEY (work_order_no) REFERENCES work_order (work_order_no),
    CONSTRAINT fk_record_checkin FOREIGN KEY (checkin_id) REFERENCES checkin (checkin_id)
) ENGINE = InnoDB COMMENT = 'E10 服务记录';

-- ---------------------------------------------------------------------
-- E11 健康档案
-- 对应联系：R15 建档（E01 1:1 E11）
-- ---------------------------------------------------------------------
CREATE TABLE health_record (
    health_id       VARCHAR(20)  NOT NULL                COMMENT '健康档案编号',
    elder_id        VARCHAR(20)  NOT NULL                COMMENT '老人编号',
    medical_history VARCHAR(300) NULL                    COMMENT '既往病史',
    allergy         VARCHAR(200) NULL                    COMMENT '过敏史',
    medication      VARCHAR(300) NULL                    COMMENT '用药情况',
    emergency_contact VARCHAR(50) NULL                   COMMENT '紧急联系人（姓名＋电话）',
    threshold_setting VARCHAR(200) NOT NULL              COMMENT '阈值设置（血压/心率/血糖/体温上下限）',
    threshold_update_time DATETIME NULL                  COMMENT '阈值更新时间（由社区卫生中心维护，调整留痕）',
    PRIMARY KEY (health_id),
    UNIQUE KEY uk_health_elder (elder_id),
    CONSTRAINT fk_health_elder FOREIGN KEY (elder_id) REFERENCES elder (elder_id)
) ENGINE = InnoDB COMMENT = 'E11 健康档案';

-- ---------------------------------------------------------------------
-- E12 健康指标
-- 对应联系：R16 采集（E11 1:N E12）
-- ---------------------------------------------------------------------
CREATE TABLE health_indicator (
    indicator_id    VARCHAR(24)  NOT NULL                COMMENT '健康指标编号',
    health_id       VARCHAR(20)  NOT NULL                COMMENT '健康档案编号',
    systolic        INT          NULL                    COMMENT '收缩压（mmHg）',
    diastolic       INT          NULL                    COMMENT '舒张压（mmHg）',
    heart_rate      INT          NULL                    COMMENT '心率（次/分）',
    blood_glucose   DECIMAL(5,1) NULL                    COMMENT '血糖（mmol/L）',
    temperature     DECIMAL(4,1) NULL                    COMMENT '体温（℃）',
    measure_time    DATETIME     NOT NULL                COMMENT '测量时间',
    abnormal_flag   TINYINT(1)   NOT NULL DEFAULT 0      COMMENT '异常标记：0 正常 1 异常',
    threshold_snapshot VARCHAR(100) NOT NULL             COMMENT '判定阈值快照（采集时所用阈值，保证历史判定可复现）',
    PRIMARY KEY (indicator_id),
    KEY idx_indicator_health (health_id, measure_time),
    KEY idx_indicator_abnormal (abnormal_flag, measure_time),
    CONSTRAINT fk_indicator_health FOREIGN KEY (health_id) REFERENCES health_record (health_id)
) ENGINE = InnoDB COMMENT = 'E12 健康指标';

-- ---------------------------------------------------------------------
-- E13 预警事件
-- 对应联系：R17 触发（E12 1:N E13）、R18 关联（E07 1:N E13）
-- 业务规则：健康类预警关联指标、超时类关联工单，二者可空其一（CHECK 兜底）
-- ---------------------------------------------------------------------
CREATE TABLE alert (
    alert_id        VARCHAR(24)  NOT NULL                COMMENT '预警编号',
    indicator_id    VARCHAR(24)  NULL                    COMMENT '健康指标编号（健康类预警必填）',
    work_order_no   VARCHAR(24)  NULL                    COMMENT '服务工单号（超时未签到类预警必填）',
    alert_type      VARCHAR(20)  NOT NULL                COMMENT '预警类型：血压偏高/心率异常/超时未签到/超围栏签到等',
    risk_level      CHAR(1)      NOT NULL                COMMENT '风险等级：高/中/低',
    alert_time      DATETIME     NOT NULL                COMMENT '预警时间',
    response_time   DATETIME     NULL                    COMMENT '响应时间',
    handle_result   VARCHAR(300) NULL                    COMMENT '处置结果',
    alert_status    VARCHAR(10)  NOT NULL DEFAULT '待处置' COMMENT '预警状态：待处置/处置中/已处置/已关闭',
    close_time      DATETIME     NULL                    COMMENT '关闭时间',
    PRIMARY KEY (alert_id),
    KEY idx_alert_status (alert_status, alert_time),
    KEY idx_alert_order (work_order_no),
    CONSTRAINT fk_alert_indicator FOREIGN KEY (indicator_id) REFERENCES health_indicator (indicator_id),
    CONSTRAINT fk_alert_wo FOREIGN KEY (work_order_no) REFERENCES work_order (work_order_no),
    CONSTRAINT ck_alert_source CHECK (indicator_id IS NOT NULL OR work_order_no IS NOT NULL)
) ENGINE = InnoDB COMMENT = 'E13 预警事件';

-- ---------------------------------------------------------------------
-- E14 投诉单
-- 对应联系：R19 投诉（E07 1:N E14）
-- ---------------------------------------------------------------------
CREATE TABLE complaint (
    complaint_id    VARCHAR(24)  NOT NULL                COMMENT '投诉单编号',
    work_order_no   VARCHAR(24)  NOT NULL                COMMENT '服务工单号',
    handle_org_id   VARCHAR(12)  NOT NULL                COMMENT '处理机构编号（街道或服务机构）',
    complainant     VARCHAR(50)  NOT NULL                COMMENT '投诉人标识（角色＋编号，如 家属:E02-001，最小必要留存）',
    complaint_type  VARCHAR(20)  NOT NULL                COMMENT '投诉类型：服务态度/服务时长/收费争议/服务质量/其他',
    complaint_content VARCHAR(500) NOT NULL              COMMENT '投诉内容',
    complaint_time  DATETIME     NOT NULL                COMMENT '投诉时间',
    first_response_time DATETIME NULL                    COMMENT '首次响应时间（时限 2 天）',
    complaint_status VARCHAR(10) NOT NULL DEFAULT '待响应' COMMENT '投诉状态：待响应/处理中/待回访/已结案/升级',
    is_escalated    TINYINT(1)   NOT NULL DEFAULT 0      COMMENT '是否升级：0 否 1 是',
    PRIMARY KEY (complaint_id),
    KEY idx_complaint_wo (work_order_no),
    KEY idx_complaint_status (complaint_status, complaint_time),
    CONSTRAINT fk_complaint_wo FOREIGN KEY (work_order_no) REFERENCES work_order (work_order_no),
    CONSTRAINT fk_complaint_org FOREIGN KEY (handle_org_id) REFERENCES org (org_id)
) ENGINE = InnoDB COMMENT = 'E14 投诉单';

-- ---------------------------------------------------------------------
-- E15 回访记录
-- 对应联系：R20 回访（E14 1:N E15）
-- ---------------------------------------------------------------------
CREATE TABLE followup (
    followup_id     VARCHAR(24)  NOT NULL                COMMENT '回访编号',
    complaint_id    VARCHAR(24)  NOT NULL                COMMENT '投诉单编号',
    followup_time   DATETIME     NOT NULL                COMMENT '回访时间',
    followup_mode   VARCHAR(10)  NOT NULL                COMMENT '回访方式：电话/上门/线上',
    conclusion      VARCHAR(100) NOT NULL                COMMENT '回访结论：满意/基本满意/不满意',
    satisfaction    TINYINT      NULL                    COMMENT '满意度（1～5）',
    rectification   VARCHAR(300) NULL                    COMMENT '整改措施',
    followup_by     VARCHAR(30)  NOT NULL                COMMENT '回访人',
    is_closed       TINYINT(1)   NOT NULL DEFAULT 0      COMMENT '是否结案：0 否 1 是（结论为不满意时不得结案）',
    PRIMARY KEY (followup_id),
    KEY idx_followup_complaint (complaint_id, followup_time),
    CONSTRAINT fk_followup_complaint FOREIGN KEY (complaint_id) REFERENCES complaint (complaint_id),
    CONSTRAINT ck_followup_score CHECK (satisfaction IS NULL OR satisfaction BETWEEN 1 AND 5)
) ENGINE = InnoDB COMMENT = 'E15 回访记录';

-- ---------------------------------------------------------------------
-- E16 结算单
-- 对应联系：R21 结算（E07 1:1 E16）、R08 承接（E04 1:N E16）
-- 业务规则：个人自付金额 = 标准金额 - 补贴金额，不得为负数
-- ---------------------------------------------------------------------
CREATE TABLE settlement (
    settlement_id   VARCHAR(24)  NOT NULL                COMMENT '结算单编号',
    work_order_no   VARCHAR(24)  NOT NULL                COMMENT '服务工单号',
    org_id          VARCHAR(12)  NOT NULL                COMMENT '服务机构编号',
    std_amount      DECIMAL(10,2) NOT NULL               COMMENT '标准金额（元）',
    subsidy_type    VARCHAR(20)  NOT NULL                COMMENT '补贴类型：失能护理补贴/助餐补贴/无补贴',
    subsidy_rate    DECIMAL(5,4) NOT NULL DEFAULT 0.0000 COMMENT '补贴比例（0～1）',
    subsidy_amount  DECIMAL(10,2) NOT NULL DEFAULT 0.00  COMMENT '补贴金额（元）',
    self_amount     DECIMAL(10,2) NOT NULL               COMMENT '个人自付金额（元）',
    pay_no          VARCHAR(32)  NULL                    COMMENT '支付流水号',
    settle_status   VARCHAR(10)  NOT NULL DEFAULT '待结算' COMMENT '结算状态：待结算/已结算/已退回',
    verify_status   VARCHAR(10)  NOT NULL DEFAULT '待核销' COMMENT '核销状态：待核销/核销中/已核销/核销失败',
    PRIMARY KEY (settlement_id),
    UNIQUE KEY uk_settle_wo (work_order_no),
    KEY idx_settle_org (org_id, settle_status),
    KEY idx_settle_verify (verify_status),
    CONSTRAINT fk_settle_wo FOREIGN KEY (work_order_no) REFERENCES work_order (work_order_no),
    CONSTRAINT fk_settle_org FOREIGN KEY (org_id) REFERENCES org (org_id),
    CONSTRAINT ck_settle_amount CHECK (self_amount = std_amount - subsidy_amount AND self_amount >= 0)
) ENGINE = InnoDB COMMENT = 'E16 结算单';

-- ---------------------------------------------------------------------
-- E17 补贴记录
-- 对应联系：R22 核销（E16 1:1 E17）
-- 业务规则：同一结算单只允许一条有效核销记录（唯一索引兜底，防重复核销）
-- ---------------------------------------------------------------------
CREATE TABLE subsidy (
    subsidy_id      VARCHAR(24)  NOT NULL                COMMENT '补贴编号',
    settlement_id   VARCHAR(24)  NOT NULL                COMMENT '结算单编号',
    subsidy_type    VARCHAR(20)  NOT NULL                COMMENT '补贴类型',
    subsidy_amount  DECIMAL(10,2) NOT NULL               COMMENT '补贴金额（元）',
    policy_basis    VARCHAR(200) NOT NULL                COMMENT '政策依据（文件名＋条款）',
    auditor         VARCHAR(30)  NULL                    COMMENT '审核人（街道经办人）',
    verify_time     DATETIME     NULL                    COMMENT '核销时间',
    verify_status   VARCHAR(10)  NOT NULL DEFAULT '待审核' COMMENT '核销状态：待审核/已核销/已驳回',
    PRIMARY KEY (subsidy_id),
    UNIQUE KEY uk_subsidy_settle (settlement_id),
    KEY idx_subsidy_verify (verify_status, verify_time),
    CONSTRAINT fk_subsidy_settle FOREIGN KEY (settlement_id) REFERENCES settlement (settlement_id)
) ENGINE = InnoDB COMMENT = 'E17 补贴记录';

-- ---------------------------------------------------------------------
-- E18 评价
-- 对应联系：R23 评价（E07 1:1 E18，同时关联 E03、E04）
-- 业务规则：一个工单一次评价，7 天内可修改 1 次；评价不得删除，可标记不展示
-- ---------------------------------------------------------------------
CREATE TABLE evaluation (
    evaluation_id   VARCHAR(24)  NOT NULL                COMMENT '评价编号',
    work_order_no   VARCHAR(24)  NOT NULL                COMMENT '服务工单号',
    staff_id        VARCHAR(20)  NOT NULL                COMMENT '服务人员编号',
    org_id          VARCHAR(12)  NOT NULL                COMMENT '服务机构编号',
    score           TINYINT      NOT NULL                COMMENT '评分（1～5）',
    tags            VARCHAR(100) NULL                    COMMENT '评价标签（准时/态度好/技能熟练/收费清楚）',
    content         VARCHAR(500) NULL                    COMMENT '评价内容',
    eval_time       DATETIME     NOT NULL                COMMENT '评价时间',
    is_modified     TINYINT(1)   NOT NULL DEFAULT 0      COMMENT '是否修改过：0 否 1 是',
    credit_change   INT          NOT NULL DEFAULT 0      COMMENT '信用分变更值（由评分换算）',
    PRIMARY KEY (evaluation_id),
    UNIQUE KEY uk_eval_wo (work_order_no),
    KEY idx_eval_staff (staff_id, eval_time),
    KEY idx_eval_org (org_id, eval_time),
    CONSTRAINT fk_eval_wo FOREIGN KEY (work_order_no) REFERENCES work_order (work_order_no),
    CONSTRAINT fk_eval_staff FOREIGN KEY (staff_id) REFERENCES staff (staff_id),
    CONSTRAINT fk_eval_org FOREIGN KEY (org_id) REFERENCES org (org_id),
    CONSTRAINT ck_eval_score CHECK (score BETWEEN 1 AND 5)
) ENGINE = InnoDB COMMENT = 'E18 评价';

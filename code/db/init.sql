-- =====================================================================
-- 居家养老管理系统 初始化数据脚本（init.sql）
-- 依赖：先执行 schema.sql
-- 内容：机构与人员、服务项目与补贴比例、健康阈值、演示用的老人档案与
--       3 张工单及其派单/签到/服务记录/结算/评价/预警/投诉回访数据。
-- 口径：金额单位元；补贴比例以小数表示（0.5000 表示 50%）。
-- =====================================================================

USE eldercare;

-- ---------- 服务机构 ----------
INSERT INTO org (org_id, org_name, uscc, contact, phone, service_scope, org_level, credit_score, org_status) VALUES
('O001', '安康养老服务中心', '91350102MA2Y0A1B2C', '林芳', '0591-87651234', '军门社区、南营社区、竹林境社区', 'A', 92, '正常'),
('O002', '颐和居家服务社',   '91350102MA2Y0D3E4F', '郑强', '0591-87655678', '军门社区、安泰社区',             'B', 85, '正常'),
('O003', '康宁护理站',       '91350102MA2Y0G5H6J', '黄敏', '0591-87659012', '南营社区、乌山社区',             'B', 80, '正常');

-- ---------- 服务人员（P05 兼任评估员） ----------
INSERT INTO staff (staff_id, org_id, name, phone, id_card, cert_no, cert_expire_date, duty_status, credit_score) VALUES
('P01', 'O001', '王秀兰', '13905012001', '350102197805120021', 'YLHY-2023-0101', '2027-06-30', '在岗', 90),
('P02', 'O001', '李建国', '13905012002', '350102198203040032', 'YLHY-2022-0115', '2026-12-31', '在岗', 86),
('P03', 'O002', '张慧',   '13905012003', '350102199001150043', 'KFHS-2024-0027', '2028-03-31', '在岗', 88),
('P04', 'O002', '陈强',   '13905012004', '350102198711220054', 'YLHY-2023-0132', '2027-09-30', '在岗', 82),
('P05', 'O001', '周敏',   '13905012005', '350102199505060065', 'PGY-2024-0009',  '2027-12-31', '在岗', 91);

-- ---------- 服务项目（补贴比例按街道政策：助浴/保洁/助餐/康复/慰藉 50%，陪同就医 40%） ----------
INSERT INTO service_item (item_id, item_name, category, std_duration, std_price, subsidy_rate, target_group, item_status) VALUES
('S01', '上门助浴', '助浴',     60, 180.00, 0.5000, '失能老人适用', '上架'),
('S02', '居家保洁', '保洁',     90, 120.00, 0.5000, '不限',         '上架'),
('S03', '助餐配送', '助餐',     30,  20.00, 0.5000, '不限',         '上架'),
('S04', '陪同就医', '陪同就医', 120, 160.00, 0.4000, '需提前 1 天',  '上架'),
('S05', '康复护理', '康复护理', 60, 200.00, 0.5000, '需评估等级',   '上架'),
('S06', '精神慰藉', '精神慰藉', 60,  80.00, 0.5000, '志愿者为主',   '上架');

-- ---------- 老人与监护人 ----------
INSERT INTO elder (elder_id, name, gender, birth_date, id_card, address, emergency_contact, phone, ability_level, archive_status) VALUES
('E2026001', '陈桂兰', '女', '1943-05-01', '350102194305010026', '福州市鼓楼区军门社区南营巷 12 号', '陈明（儿子）', '13800132046', '轻度失能', '已备案'),
('E2026002', '林依伯', '男', '1940-11-20', '350102194011200031', '福州市鼓楼区安泰社区桂枝里 5 号', '林晓（女儿）', '13800132047', '中度失能', '已备案'),
('E2026003', '王水妹', '女', '1948-02-08', '350102194802080048', '福州市鼓楼区竹林境社区花巷 3 号', '王强（儿子）', '13800132048', '能力完好', '待备案');

INSERT INTO guardian (guardian_id, elder_id, name, relation, phone, id_card, auth_doc_no, auth_status, auth_expire_date) VALUES
('G2026001', 'E2026001', '陈明', '儿子', '13800132046', '350102197203150011', 'SQ-2026-0007', '生效中', '2027-12-19'),
('G2026002', 'E2026002', '林晓', '女儿', '13800132047', '350102197508220022', 'SQ-2026-0011', '生效中', '2027-06-30');

-- ---------- 能力评估（得分 6 项量表，4 分对应轻度失能） ----------
INSERT INTO assessment (assessment_id, elder_id, assessor_id, score, ability_level, assess_date, review_status, review_opinion, filing_status) VALUES
('A2026001', 'E2026001', 'P05', 4, '轻度失能', '2026-12-21', '已复核', '与现场一致，同意备案', '已备案'),
('A2026002', 'E2026002', 'P05', 3, '中度失能', '2026-12-22', '已复核', '同意备案',             '已备案');

-- ---------- 健康档案与指标（阈值由社区卫生中心设定） ----------
INSERT INTO health_record (health_id, elder_id, medical_history, allergy, medication, emergency_contact, threshold_setting, threshold_update_time) VALUES
('H2026001', 'E2026001', '高血压 10 年、2 型糖尿病', '青霉素过敏', '苯磺酸氨氯地平 5 mg 每日一次', '陈明 13800132046',
 '收缩压 90～140；舒张压 60～90；心率 55～100；血糖 3.9～7.8；体温 36.0～37.3', '2026-11-30 09:00:00'),
('H2026002', 'E2026002', '脑梗后遗症、高血脂', '无', '阿托伐他汀 20 mg 每晚一次', '林晓 13800132047',
 '收缩压 90～150；舒张压 60～95；心率 55～100；血糖 3.9～8.5；体温 36.0～37.3', '2026-11-30 09:10:00');

INSERT INTO health_indicator (indicator_id, health_id, systolic, diastolic, heart_rate, blood_glucose, temperature, measure_time, abnormal_flag, threshold_snapshot) VALUES
('I20261220001', 'H2026001', 152, 94, 88, 7.1, 36.6, '2026-12-20 08:15:00', 1, '收缩压 ≤140；舒张压 ≤90'),
('I20261224001', 'H2026001', 136, 86, 82, 6.4, 36.5, '2026-12-24 08:10:00', 0, '收缩压 ≤140；舒张压 ≤90'),
('I20261223001', 'H2026002', 148, 92, 96, 8.2, 36.7, '2026-12-23 07:50:00', 1, '收缩压 ≤150；舒张压 ≤95');

-- ---------- 服务工单 ----------
INSERT INTO work_order (work_order_no, elder_id, guardian_id, item_id, service_date, time_slot, address, contact, contact_phone, std_price, book_time, order_status) VALUES
('WO20261223001', 'E2026001', 'G2026001', 'S01', '2026-12-23', '09:00-09:30', '福州市鼓楼区军门社区南营巷 12 号', '陈明（儿子）', '13800132046', 180.00, '2026-12-22 20:12:00', '待派单'),
('WO20261221002', 'E2026001', 'G2026001', 'S02', '2026-12-21', '14:00-14:30', '福州市鼓楼区军门社区南营巷 12 号', '陈明（儿子）', '13800132046', 120.00, '2026-12-20 19:30:00', '已完成'),
('WO20261218003', 'E2026001', 'G2026001', 'S03', '2026-12-18', '11:30-12:00', '福州市鼓楼区军门社区南营巷 12 号', '陈明（儿子）', '13800132046',  20.00, '2026-12-17 18:05:00', '已完成'),
('WO20261224004', 'E2026002', 'G2026002', 'S05', '2026-12-24', '10:00-10:30', '福州市鼓楼区安泰社区桂枝里 5 号', '林晓（女儿）', '13800132047', 200.00, '2026-12-23 21:40:00', '已派单');

-- ---------- 派单记录（改派新增记录，原记录保留） ----------
INSERT INTO dispatch (dispatch_id, work_order_no, org_id, staff_id, dispatch_time, confirm_time, dispatch_status, reassign_reason, supervisor) VALUES
('D20261221001', 'WO20261221002', 'O001', 'P02', '2026-12-20 20:05:00', '2026-12-20 20:09:00', '已确认', NULL, NULL),
('D20261218001', 'WO20261218003', 'O002', 'P04', '2026-12-17 18:30:00', '2026-12-17 18:33:00', '已确认', NULL, NULL),
('D20261224001', 'WO20261224004', 'O002', 'P03', '2026-12-23 21:55:00', '2026-12-23 21:58:00', '已确认', NULL, NULL);

-- ---------- 签到记录 ----------
INSERT INTO checkin (checkin_id, work_order_no, staff_id, checkin_time, checkin_location, fence_distance, checkout_time, service_minutes, checkin_status) VALUES
('C20261221001', 'WO20261221002', 'P02', '2026-12-21 14:02:00', '119.2965,26.0745', 42,  '2026-12-21 15:31:00', 89, '正常'),
('C20261218001', 'WO20261218003', 'P04', '2026-12-18 11:38:00', '119.2971,26.0749', 68,  '2026-12-18 11:52:00', 14, '正常');

-- ---------- 服务记录 ----------
INSERT INTO service_record (record_id, work_order_no, checkin_id, service_list, service_content, actual_minutes, photo_before, photo_after, elder_sign, confirm_time, record_status) VALUES
('R20261221001', 'WO20261221002', 'C20261221001', '居室清洁、床铺整理、垃圾清运', '厨房油污重点清理；阳台玻璃未擦，老人表示不需要', 89, '/photo/WO20261221002_before.jpg', '/photo/WO20261221002_after.jpg', '陈桂兰', '2026-12-21 15:40:00', '已确认'),
('R20261218001', 'WO20261218003', 'C20261218001', '助餐配送、餐后收拾', '午餐按低盐标准配送，餐后收拾完毕',           14, '/photo/WO20261218003_before.jpg', '/photo/WO20261218003_after.jpg', '陈桂兰', '2026-12-18 12:00:00', '已确认');

-- ---------- 预警事件（健康类 + 超时未签到类） ----------
INSERT INTO alert (alert_id, indicator_id, work_order_no, alert_type, risk_level, alert_time, response_time, handle_result, alert_status, close_time) VALUES
('AL20261220002', 'I20261220001', NULL, '血压偏高',     '中', '2026-12-20 08:15:00', '2026-12-20 09:02:00', '已联系家属复测，数值回落至 136/86', '已处置', '2026-12-20 10:30:00'),
('AL20261223001', NULL, 'WO20261223001', '超时未签到', '高', '2026-12-23 09:40:00', NULL, NULL, '待处置', NULL);

-- ---------- 投诉与回访 ----------
INSERT INTO complaint (complaint_id, work_order_no, handle_org_id, complainant, complaint_type, complaint_content, complaint_time, first_response_time, complaint_status, is_escalated) VALUES
('CT20261221001', 'WO20261221002', 'O001', '家属:G2026001', '服务时长', '预约 90 分钟，实际服务不足 90 分钟', '2026-12-21 16:10:00', '2026-12-21 17:05:00', '已结案', 0);

INSERT INTO followup (followup_id, complaint_id, followup_time, followup_mode, conclusion, satisfaction, rectification, followup_by, is_closed) VALUES
('F20261222001', 'CT20261221001', '2026-12-22 10:20:00', '电话', '满意', 4, '补做 20 分钟厨房深度清洁，已与家属确认', '街道 张丽', 1);

-- ---------- 结算单与补贴记录 ----------
INSERT INTO settlement (settlement_id, work_order_no, org_id, std_amount, subsidy_type, subsidy_rate, subsidy_amount, self_amount, pay_no, settle_status, verify_status) VALUES
('ST20261221001', 'WO20261221002', 'O001', 120.00, '失能护理补贴', 0.5000, 60.00, 60.00, 'PAY20261221001', '已结算', '已核销'),
('ST20261218001', 'WO20261218003', 'O002',  20.00, '助餐补贴',     0.5000, 10.00, 10.00, 'PAY20261218001', '已结算', '已核销');

INSERT INTO subsidy (subsidy_id, settlement_id, subsidy_type, subsidy_amount, policy_basis, auditor, verify_time, verify_status) VALUES
('SB20261221001', 'ST20261221001', '失能护理补贴', 60.00, '《鼓楼区居家养老服务补贴办法》第 7 条', '街道 张丽', '2026-12-22 09:30:00', '已核销'),
('SB20261218001', 'ST20261218001', '助餐补贴',     10.00, '《鼓楼区居家养老服务补贴办法》第 9 条', '街道 张丽', '2026-12-19 09:10:00', '已核销');

-- ---------- 评价 ----------
INSERT INTO evaluation (evaluation_id, work_order_no, staff_id, org_id, score, tags, content, eval_time, is_modified, credit_change) VALUES
('EV20261218001', 'WO20261218003', 'P04', 'O002', 5, '准时,态度好', '师傅很细心，饭菜温度合适。', '2026-12-18 12:20:00', 0, 2);

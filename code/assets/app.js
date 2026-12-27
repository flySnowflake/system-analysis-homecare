/* 居家养老服务平台 · 演示版
 * 单页应用：9 个界面（用户端 5 + 管理端 4），数据存 localStorage，可重置。
 * 数据模型对应第 5 章实体：订单=服务工单 E07，派单 E08，签到 E09，结算 E16，补贴 E17，评价 E18。
 */

const KEY = 'yl_demo_v1';

/* ---------------- 基础数据 ---------------- */
const SERVICES = [
  { id: 'S01', name: '上门助浴', desc: '协助擦浴、沐浴，含水温和防滑保护', price: 180, subsidy: 0.5, dur: 60, tag: '失能老人适用' },
  { id: 'S02', name: '居家保洁', desc: '居室清洁、床铺整理、垃圾清运', price: 120, subsidy: 0.5, dur: 90, tag: '每周可约' },
  { id: 'S03', name: '助餐配送', desc: '午餐或晚餐配送，按时段送达', price: 20, subsidy: 0.5, dur: 30, tag: '每日可约' },
  { id: 'S04', name: '陪同就医', desc: '陪同挂号、取药、返程，不含医疗行为', price: 160, subsidy: 0.4, dur: 120, tag: '需提前 1 天' },
  { id: 'S05', name: '康复护理', desc: '肢体功能训练、压疮护理指导', price: 200, subsidy: 0.5, dur: 60, tag: '需评估等级' },
  { id: 'S06', name: '精神慰藉', desc: '陪聊、心理疏导、代读书报', price: 80, subsidy: 0.5, dur: 60, tag: '志愿者为主' },
];

const STAFF = [
  { id: 'P01', name: '王秀兰', org: '安康养老服务中心', cert: '养老护理员四级', load: 2 },
  { id: 'P02', name: '李建国', org: '安康养老服务中心', cert: '养老护理员三级', load: 1 },
  { id: 'P03', name: '张慧', org: '颐和居家服务社', cert: '康复护理师', load: 3 },
  { id: 'P04', name: '陈强', org: '颐和居家服务社', cert: '养老护理员四级', load: 0 },
];

function seed() {
  const now = Date.now();
  const day = 86400000;
  return {
    elder: { id: 'E2026001', name: '陈桂兰', sex: '女', birth: '1943-05', level: '轻度失能', address: '福州市鼓楼区军门社区南营巷 12 号', contact: '陈明（儿子）', phone: '138****2046', assess: 62 },
    credit: 605,
    orders: [
      { no: 'WO20261223001', item: 'S01', date: '2026-12-23', slot: '09:00-09:30', status: '待派单', staff: '', created: now - day * 1, checkin: '', checkout: '', photos: 0 },
      { no: 'WO20261221002', item: 'S02', date: '2026-12-21', slot: '14:00-14:30', status: '已完成', staff: 'P02', created: now - day * 3, checkin: '2026-12-21 14:02', checkout: '2026-12-21 15:31', photos: 2 },
      { no: 'WO20261218003', item: 'S03', date: '2026-12-18', slot: '11:30-12:00', status: '已完成', staff: 'P04', created: now - day * 6, checkin: '2026-12-18 11:38', checkout: '2026-12-18 11:52', photos: 1 },
    ],
    alerts: [
      { id: 'AL20261222001', type: '超时未签到', level: '高', order: 'WO20261223001', time: '2026-12-23 09:40', status: '待处置', handle: '' },
      { id: 'AL20261220002', type: '血压偏高', level: '中', order: 'WO20261221002', time: '2026-12-20 08:15', status: '已处置', handle: '已联系家属复测，数值回落' },
    ],
    settlements: [
      { no: 'ST20261221001', order: 'WO20261221002', std: 120, subsidy: 60, self: 60, status: '已核销', pay: 'PAY20261221001' },
    ],
    reviews: [
      { order: 'WO20261218003', score: 5, tags: ['准时', '态度好'], text: '师傅很细心，饭菜温度合适。' },
    ],
  };
}

/* ---------------- 存储 ---------------- */
let DB = load();
function load() {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) return JSON.parse(raw);
  } catch (e) { /* 忽略损坏数据 */ }
  const d = seed();
  localStorage.setItem(KEY, JSON.stringify(d));
  return d;
}
function save() { localStorage.setItem(KEY, JSON.stringify(DB)); }

/* ---------------- 工具 ---------------- */
const $ = (s, r = document) => r.querySelector(s);
const money = (n) => '¥' + Number(n).toFixed(2);
const itemOf = (id) => SERVICES.find(s => s.id === id) || { name: '未知项目', price: 0, subsidy: 0 };
const staffOf = (id) => STAFF.find(s => s.id === id) || { name: '—' };

function toast(msg) {
  const t = $('#toast');
  t.textContent = msg;
  t.classList.add('show');
  clearTimeout(t._timer);
  t._timer = setTimeout(() => t.classList.remove('show'), 1800);
}

function nextNo(prefix) {
  const d = new Date();
  const ymd = `${d.getFullYear()}${String(d.getMonth() + 1).padStart(2, '0')}${String(d.getDate()).padStart(2, '0')}`;
  return `${prefix}${ymd}${String(Math.floor(Math.random() * 900) + 100)}`;
}

function statusTag(s) {
  const map = {
    '待派单': 'warn', '已派单': '', '服务中': '', '已完成': 'ok',
    '待处置': 'danger', '已处置': 'ok', '待核销': 'warn', '已核销': 'ok',
  };
  return `<span class="tag ${map[s] || 'gray'}">${s}</span>`;
}

/* ---------------- 路由 ---------------- */
const NAV = {
  user: [
    ['login', '登录与身份'], ['profile', '老人建档'], ['booking', '服务预约'],
    ['progress', '服务进度'], ['review', '评价与投诉'], ['report', '我的数据'],
  ],
  admin: [
    ['dispatch', '工单派单'], ['alert', '健康与超时预警'],
    ['settle', '费用结算与补贴'], ['report', '统计报表'],
  ],
};

let role = 'user';
let route = 'login';

function go(r) {
  route = r;
  if (NAV.admin.some(x => x[0] === r)) role = 'admin';
  if (['login', 'profile', 'booking', 'progress', 'review'].includes(r)) role = 'user';
  location.hash = '#/' + r;
}

function paintChrome() {
  $('#roleSwitch').querySelectorAll('button').forEach(b => {
    b.classList.toggle('active', b.dataset.role === role);
  });
  const bar = $('#tabBar');
  bar.innerHTML = NAV[role].map(([k, t]) =>
    `<button data-go="${k}" class="${route === k ? 'active' : ''}">${t}</button>`).join('');
  bar.querySelectorAll('button').forEach(b => b.onclick = () => go(b.dataset.go));
  $('#footState').textContent = `当前角色：${role === 'user' ? '用户端' : '管理端'}　数据已本地保存`;
}

/* ---------------- 视图 ---------------- */
const V = {};

/* 1 登录 */
V.login = () => `
  <div class="login-wrap">
    <div class="card login-card">
      <h2>选择身份并登录</h2>
      <div class="identities" id="ids">
        ${['老人本人', '家属（监护人）', '服务人员', '服务机构', '街道管理员', '客服'].map((t, i) =>
          `<div class="identity ${i === 1 ? 'active' : ''}" data-id="${i}">${t}</div>`).join('')}
      </div>
      <div class="field"><label>手机号</label><input type="tel" id="phone" value="13800138000"></div>
      <div class="row">
        <div class="field"><label>验证码</label><input type="text" id="code" value="123456"></div>
        <div class="field" style="flex:0 0 130px"><label>&nbsp;</label>
          <button class="btn line" id="sendCode" style="width:100%">获取验证码</button></div>
      </div>
      <label class="hint"><input type="checkbox" id="agree" checked> 我已阅读并同意《隐私政策》与《实名认证协议》</label>
      <div style="margin-top:16px"><button class="btn" id="doLogin" style="width:100%">登录</button></div>
      <p class="hint demo-only" style="margin-top:12px">演示说明：验证码固定 123456；选择"街道管理员"登录后进入管理端。</p>
    </div>
  </div>`;

V.login.bind = () => {
  let who = 1;
  $('#ids').querySelectorAll('.identity').forEach(el => el.onclick = () => {
    who = Number(el.dataset.id);
    $('#ids').querySelectorAll('.identity').forEach(x => x.classList.toggle('active', x === el));
  });
  $('#sendCode').onclick = () => toast('验证码已发送（演示：123456）');
  $('#doLogin').onclick = () => {
    if (!$('#agree').checked) return toast('请先同意隐私政策');
    if ($('#code').value.trim() !== '123456') return toast('验证码不正确');
    toast('登录成功');
    go(who === 4 || who === 5 ? 'dispatch' : (who === 2 ? 'profile' : 'progress'));
  };
};

/* 2 老人建档 */
V.profile = () => {
  const e = DB.elder;
  const items = ['进食', '洗澡', '穿衣', '如厕', '室内行走', '上下楼'];
  return `
  <div class="page-head"><h1>老人建档与能力评估</h1><span>对应用例 UC02　编号 ${e.id}</span></div>
  <div class="grid c2">
    <div class="card">
      <h2>基本信息</h2>
      <div class="row">
        <div class="field"><label>姓名</label><input id="pName" value="${e.name}"></div>
        <div class="field"><label>性别</label>
          <select id="pSex"><option ${e.sex === '女' ? 'selected' : ''}>女</option><option ${e.sex === '男' ? 'selected' : ''}>男</option></select></div>
        <div class="field"><label>出生年月</label><input id="pBirth" value="${e.birth}"></div>
      </div>
      <div class="field"><label>居住地址</label><input id="pAddr" value="${e.address}"></div>
      <div class="row">
        <div class="field"><label>紧急联系人</label><input id="pContact" value="${e.contact}"></div>
        <div class="field"><label>联系电话</label><input id="pPhone" value="${e.phone}"></div>
      </div>
      <h2 style="margin-top:18px">能力评估（6 项，可独立完成计 1 分）</h2>
      <div id="assess">${items.map((t, i) =>
        `<label class="hint" style="display:block;margin:6px 0">
          <input type="checkbox" class="as" ${i < 4 ? 'checked' : ''}> ${t}</label>`).join('')}</div>
      <label class="hint" style="display:block;margin-top:12px">
        <input type="checkbox" id="guard" checked> 监护人已签署授权书（授权有效期 12 个月）</label>
      <div style="margin-top:16px">
        <button class="btn" id="saveProfile">保存并进入预约</button>
      </div>
    </div>
    <div class="card">
      <h2>评估结果</h2>
      <p>当前能力等级：<b id="level">${e.level}</b></p>
      <p class="hint">量表得分越高表示自理能力越好。系统按得分区间给出等级：≥5 能力完好、4 轻度失能、2～3 中度失能、≤1 重度失能。</p>
      <div class="timeline">
        <li class="done"><div class="t">建档提交</div><div class="d">2026-12-20 10:12　家属 陈明</div></li>
        <li class="done"><div class="t">评估完成</div><div class="d">2026-12-21 15:30　评估员 周敏　得分 ${e.assess / 10 | 0}</div></li>
        <li class="now"><div class="t">街道备案</div><div class="d">待街道审核（演示中视为已备案）</div></li>
      </div>
    </div>
  </div>`;
};

V.profile.bind = () => {
  const calc = () => {
    const n = [...document.querySelectorAll('.as')].filter(x => x.checked).length;
    const lv = n >= 5 ? '能力完好' : n === 4 ? '轻度失能' : n >= 2 ? '中度失能' : '重度失能';
    $('#level').textContent = lv;
    return lv;
  };
  document.querySelectorAll('.as').forEach(x => x.onchange = calc);
  $('#saveProfile').onclick = () => {
    if (!$('#pName').value.trim()) return toast('请填写姓名');
    if (!$('#guard').checked) return toast('请先签署监护人授权');
    Object.assign(DB.elder, {
      name: $('#pName').value.trim(), sex: $('#pSex').value, birth: $('#pBirth').value,
      address: $('#pAddr').value, contact: $('#pContact').value, phone: $('#pPhone').value,
      level: calc(),
    });
    save(); toast('档案已保存'); go('booking');
  };
};

/* 3 预约 */
V.booking = () => {
  const e = DB.elder;
  return `
  <div class="page-head"><h1>服务预约</h1><span>补贴资格以街道审核为准</span></div>
  <div class="grid c2">
    <div class="card">
      <h2>选择服务项目</h2>
      <div class="items" id="items">
        ${SERVICES.map(s => `
          <div class="item" data-id="${s.id}">
            <div class="name">${s.name} <span class="tag">${s.tag}</span></div>
            <div class="desc">${s.desc}　标准时长 ${s.dur} 分钟</div>
            <div class="price">${money(s.price)} <small>补贴 ${s.subsidy * 100}%　自付 ${money(s.price * (1 - s.subsidy))}</small></div>
          </div>`).join('')}
      </div>
      <h2 style="margin-top:18px">服务时间</h2>
      <div class="row">
        <div class="field"><label>日期</label><input id="bDate" type="text" value="2026-12-24"></div>
        <div class="field"><label>时段（30 分钟粒度）</label>
          <select id="bSlot">
            <option>08:00-08:30</option><option selected>09:00-09:30</option>
            <option>10:00-10:30</option><option>14:00-14:30</option><option>15:00-15:30</option>
          </select></div>
      </div>
      <h2 style="margin-top:12px">服务地址与联系人</h2>
      <div class="field"><label>地址</label><input id="bAddr" value="${e.address}"></div>
      <div class="row">
        <div class="field"><label>联系人</label><input id="bContact" value="${e.contact}"></div>
        <div class="field"><label>电话</label><input id="bPhone" value="${e.phone}"></div>
      </div>
    </div>
    <div class="card">
      <h2>预约确认</h2>
      <table>
        <tr><th>服务对象</th><td>${e.name}（${e.level}）</td></tr>
        <tr><th>已选项目</th><td id="sumItem">—</td></tr>
        <tr><th>标准价格</th><td id="sumStd">—</td></tr>
        <tr><th>补贴金额</th><td id="sumSub">—</td></tr>
        <tr><th>个人自付</th><td id="sumSelf" style="color:#C24A00;font-weight:700">—</td></tr>
      </table>
      <p class="hint" style="margin-top:12px">同一老人同一时段仅保留 1 个有效工单；开始前 2 小时可取消或改约。</p>
      <div style="margin-top:14px"><button class="btn" id="submitOrder" style="width:100%" disabled>确认预约，查看服务进度</button></div>
    </div>
  </div>`;
};

V.booking.bind = () => {
  let picked = 'S01';
  const mark = () => $('#items').querySelectorAll('.item').forEach(x =>
    x.classList.toggle('active', x.dataset.id === picked));
  const refresh = () => {
    const s = itemOf(picked);
    const sub = s.price * s.subsidy;
    $('#sumItem').textContent = picked ? `${s.name} · ${s.dur} 分钟` : '—';
    $('#sumStd').textContent = picked ? money(s.price) : '—';
    $('#sumSub').textContent = picked ? money(sub) : '—';
    $('#sumSelf').textContent = picked ? money(s.price - sub) : '—';
    $('#submitOrder').disabled = !picked;
  };
  $('#items').querySelectorAll('.item').forEach(el => el.onclick = () => {
    picked = el.dataset.id;
    $('#items').querySelectorAll('.item').forEach(x => x.classList.toggle('active', x === el));
    refresh();
  });
  $('#submitOrder').onclick = () => {
    const no = nextNo('WO');
    DB.orders.unshift({
      no, item: picked, date: $('#bDate').value, slot: $('#bSlot').value,
      status: '待派单', staff: '', created: Date.now(), checkin: '', checkout: '', photos: 0,
    });
    save();
    toast(`预约成功，工单号 ${no}`);
    go('progress');
  };
  mark();
  refresh();
};

/* 4 进度 */
V.progress = () => {
  const rows = DB.orders.map(o => {
    const s = itemOf(o.item);
    return `
      <div class="card" style="margin-bottom:12px">
        <div style="display:flex;justify-content:space-between;align-items:center">
          <div><b>${s.name}</b>　<span class="hint">${o.no}</span></div>
          <div>${statusTag(o.status)}</div>
        </div>
        <div class="hint" style="margin:6px 0 10px">
          预约 ${o.date} ${o.slot}　服务人员 ${o.staff ? staffOf(o.staff).name : '待指派'}</div>
        <div class="timeline">
          <li class="done"><div class="t">下单</div><div class="d">${o.date} ${o.slot}</div></li>
          <li class="${o.status === '待派单' ? 'now' : 'done'}"><div class="t">派单</div>
            <div class="d">${o.staff ? staffOf(o.staff).name + '　' + staffOf(o.staff).org : '待调度员指派'}</div></li>
          <li class="${o.status === '服务中' ? 'now' : (['已完成'].includes(o.status) ? 'done' : '')}">
            <div class="t">签到</div><div class="d">${o.checkin || '未签到'}</div></li>
          <li class="${o.status === '已完成' ? 'done' : ''}"><div class="t">服务完成</div>
            <div class="d">${o.checkout || '—'}</div></li>
        </div>
        <div style="margin-top:12px;display:flex;gap:8px">
          ${o.status === '已派单' ? `<button class="btn sm" data-act="checkin" data-no="${o.no}">模拟签到</button>` : ''}
          ${o.status === '服务中' ? `<button class="btn sm teal" data-act="checkout" data-no="${o.no}">模拟签退</button>` : ''}
          ${o.status === '已完成' ? `<button class="btn sm line" data-act="review" data-no="${o.no}">去评价</button>` : ''}
          <button class="btn sm line" data-act="detail" data-no="${o.no}">查看详情</button>
        </div>
      </div>`;
  }).join('');
  return `<div class="page-head"><h1>服务进度</h1><span>共 ${DB.orders.length} 个工单</span></div>
    ${rows || '<div class="empty">暂无工单</div>'}`;
};

V.progress.bind = () => {
  document.querySelectorAll('[data-act]').forEach(b => b.onclick = () => {
    const o = DB.orders.find(x => x.no === b.dataset.no);
    const act = b.dataset.act;
    if (act === 'checkin') {
      if (!o.staff) return toast('工单尚未派单');
      o.status = '服务中'; o.checkin = new Date().toLocaleString('zh-CN'); o.photos = 1;
      save(); toast('签到成功（围栏内，已留痕）'); render();
    } else if (act === 'checkout') {
      o.status = '已完成'; o.checkout = new Date().toLocaleString('zh-CN'); o.photos = 2;
      save(); toast('签退成功，服务时长已计算'); render();
    } else if (act === 'review') {
      go('review');
    } else {
      toast(`工单 ${o.no}：${o.status}，服务人员 ${o.staff ? staffOf(o.staff).name : '未指派'}`);
    }
  });
};

/* 5 评价 */
V.review = () => {
  const done = DB.orders.filter(o => o.status === '已完成');
  return `
  <div class="page-head"><h1>服务评价与投诉</h1><span>信用分 ${DB.credit}</span></div>
  <div class="grid c2">
    <div class="card">
      <h2>提交评价</h2>
      <div class="field"><label>选择工单</label>
        <select id="rOrder">${done.length ? done.map(o =>
          `<option value="${o.no}">${o.no}　${itemOf(o.item).name}</option>`).join('') : '<option value="">暂无可评价工单</option>'}</select></div>
      <div class="field"><label>评分</label>
        <select id="rScore">${[5, 4, 3, 2, 1].map(n => `<option value="${n}">${n} 星</option>`).join('')}</select></div>
      <div class="field"><label>标签</label>
        <label class="hint"><input type="checkbox" class="rt" value="准时" checked> 准时</label>
        <label class="hint"><input type="checkbox" class="rt" value="态度好" checked> 态度好</label>
        <label class="hint"><input type="checkbox" class="rt" value="技能熟练"> 技能熟练</label>
        <label class="hint"><input type="checkbox" class="rt" value="收费清楚"> 收费清楚</label></div>
      <div class="field"><label>评价内容</label><textarea id="rText" rows="3" placeholder="可以写服务过程中的感受"></textarea></div>
      <button class="btn" id="saveReview">提交评价（信用 +5）</button>
    </div>
    <div class="card">
      <h2>历史评价</h2>
      ${DB.reviews.length ? `<table><tr><th>工单</th><th>评分</th><th>内容</th></tr>
        ${DB.reviews.map(r => `<tr><td>${r.order}</td><td>${r.score} 星</td><td>${r.text || '—'}</td></tr>`).join('')}
        </table>` : '<div class="empty">暂无评价</div>'}
      <h2 style="margin-top:18px">投诉入口</h2>
      <p class="hint">如对服务不满意，可直接投诉，客服将在 48 小时内首次响应。</p>
      <button class="btn line" id="complain">提交投诉</button>
    </div>
  </div>`;
};

V.review.bind = () => {
  $('#saveReview').onclick = () => {
    const order = $('#rOrder').value;
    if (!order) return toast('暂无可评价工单');
    if (DB.reviews.some(r => r.order === order)) return toast('该工单已评价');
    const tags = [...document.querySelectorAll('.rt')].filter(x => x.checked).map(x => x.value);
    DB.reviews.unshift({ order, score: Number($('#rScore').value), tags, text: $('#rText').value.trim() });
    DB.credit += 5; save(); toast('评价已提交，信用分 +5'); render();
  };
  $('#complain').onclick = () => toast('投诉已受理，编号 CP' + Date.now().toString().slice(-6));
};

/* 6 派单（管理端） */
V.dispatch = () => {
  const wait = DB.orders.filter(o => o.status === '待派单');
  const doing = DB.orders.filter(o => o.status !== '待派单');
  return `
  <div class="page-head"><h1>工单派单与改派</h1><span>待派 ${wait.length} 单</span></div>
  <div class="card" style="margin-bottom:16px">
    <h2>待派工单</h2>
    ${wait.length ? `<table>
      <tr><th>工单号</th><th>服务项目</th><th>预约时间</th><th>地址</th><th>指派人员</th><th>操作</th></tr>
      ${wait.map(o => `<tr>
        <td>${o.no}</td><td>${itemOf(o.item).name}</td><td>${o.date} ${o.slot}</td>
        <td>${DB.elder.address.slice(0, 16)}…</td>
        <td><select id="sel_${o.no}">${STAFF.map(s =>
          `<option value="${s.id}">${s.name}（${s.org}·在岗 ${s.load} 单）</option>`).join('')}</select></td>
        <td><button class="btn sm" data-assign="${o.no}">派单</button></td></tr>`).join('')}
      </table>` : '<div class="empty">暂无待派工单</div>'}
  </div>
  <div class="card">
    <h2>在办与已完成</h2>
    <table>
      <tr><th>工单号</th><th>项目</th><th>服务人员</th><th>状态</th><th>操作</th></tr>
      ${doing.map(o => `<tr><td>${o.no}</td><td>${itemOf(o.item).name}</td>
        <td>${o.staff ? staffOf(o.staff).name : '—'}</td><td>${statusTag(o.status)}</td>
        <td>${o.status === '已派单' ? `<button class="btn sm line" data-reassign="${o.no}">改派</button>` : '—'}</td></tr>`).join('')}
    </table>
  </div>`;
};

V.dispatch.bind = () => {
  document.querySelectorAll('[data-assign]').forEach(b => b.onclick = () => {
    const no = b.dataset.assign;
    const o = DB.orders.find(x => x.no === no);
    const staff = document.getElementById('sel_' + no).value;
    o.staff = staff; o.status = '已派单';
    save(); toast(`已派给 ${staffOf(staff).name}`); render();
  });
  document.querySelectorAll('[data-reassign]').forEach(b => b.onclick = () => {
    const o = DB.orders.find(x => x.no === b.dataset.reassign);
    const idx = STAFF.findIndex(s => s.id === o.staff);
    o.staff = STAFF[(idx + 1) % STAFF.length].id;
    save(); toast(`已改派给 ${staffOf(o.staff).name}`); render();
  });
};

/* 7 预警 */
V.alert = () => `
  <div class="page-head"><h1>健康与超时预警</h1><span>待处置 ${DB.alerts.filter(a => a.status === '待处置').length} 条</span></div>
  <div class="card">
    <table>
      <tr><th>预警编号</th><th>类型</th><th>等级</th><th>关联工单</th><th>发生时间</th><th>状态</th><th>处置</th></tr>
      ${DB.alerts.map(a => `<tr>
        <td>${a.id}</td><td>${a.type}</td>
        <td>${a.level === '高' ? '<span class="tag danger">高</span>' : '<span class="tag warn">中</span>'}</td>
        <td>${a.order}</td><td>${a.time}</td><td>${statusTag(a.status)}</td>
        <td>${a.status === '待处置'
          ? `<button class="btn sm" data-deal="${a.id}">处置</button>`
          : `<span class="hint">${a.handle}</span>`}</td></tr>`).join('')}
    </table>
    <p class="hint" style="margin-top:12px">处置规则：高风险 30 分钟内响应，中风险 2 小时内响应；处置结果写入预警事件并通知家属。</p>
  </div>`;

V.alert.bind = () => {
  document.querySelectorAll('[data-deal]').forEach(b => b.onclick = () => {
    const a = DB.alerts.find(x => x.id === b.dataset.deal);
    a.status = '已处置'; a.handle = '已联系家属并记录处置结果';
    save(); toast('已处置并通知家属'); render();
  });
};

/* 8 结算 */
V.settle = () => {
  const canSettle = DB.orders.filter(o => o.status === '已完成' && !DB.settlements.some(s => s.order === o.no));
  return `
  <div class="page-head"><h1>费用结算与补贴核销</h1><span>待核销 ${DB.settlements.filter(s => s.status === '待核销').length} 单</span></div>
  <div class="card" style="margin-bottom:16px">
    <h2>可结算工单</h2>
    ${canSettle.length ? `<table><tr><th>工单号</th><th>项目</th><th>标准金额</th><th>操作</th></tr>
      ${canSettle.map(o => `<tr><td>${o.no}</td><td>${itemOf(o.item).name}</td>
        <td>${money(itemOf(o.item).price)}</td>
        <td><button class="btn sm" data-settle="${o.no}">生成结算单</button></td></tr>`).join('')}
      </table>` : '<div class="empty">暂无可结算工单</div>'}
  </div>
  <div class="card">
    <h2>结算单</h2>
    ${DB.settlements.length ? `<table>
      <tr><th>结算单号</th><th>工单</th><th>标准金额</th><th>补贴</th><th>个人自付</th><th>支付流水</th><th>状态</th><th>操作</th></tr>
      ${DB.settlements.map(s => `<tr>
        <td>${s.no}</td><td>${s.order}</td><td>${money(s.std)}</td>
        <td>${money(s.subsidy)}</td><td>${money(s.self)}</td><td>${s.pay || '—'}</td>
        <td>${statusTag(s.status)}</td>
        <td>${s.status === '待核销'
          ? `<button class="btn sm" data-verify="${s.no}">核销</button>` : '—'}</td></tr>`).join('')}
      </table>` : '<div class="empty">暂无结算单</div>'}
    <p class="hint" style="margin-top:12px">补贴比例按项目标准（50%／40%），核销由街道审核；补贴记录与结算单分离，便于审计追溯。</p>
  </div>`;
};

V.settle.bind = () => {
  document.querySelectorAll('[data-settle]').forEach(b => b.onclick = () => {
    const o = DB.orders.find(x => x.no === b.dataset.settle);
    const s = itemOf(o.item);
    const sub = s.price * s.subsidy;
    DB.settlements.unshift({
      no: nextNo('ST'), order: o.no, std: s.price, subsidy: sub,
      self: s.price - sub, status: '待核销', pay: '',
    });
    save(); toast('结算单已生成，待街道核销'); render();
  });
  document.querySelectorAll('[data-verify]').forEach(b => b.onclick = () => {
    const s = DB.settlements.find(x => x.no === b.dataset.verify);
    s.status = '已核销'; s.pay = nextNo('PAY');
    save(); toast('核销完成，支付流水已生成'); render();
  });
};

/* 9 报表 */
V.report = () => {
  const total = DB.orders.length;
  const done = DB.orders.filter(o => o.status === '已完成').length;
  const sub = DB.settlements.reduce((a, s) => a + s.subsidy, 0);
  const alerts = DB.alerts.length;
  const weeks = ['第1周', '第2周', '第3周', '第4周'];
  const vals = [3, 5, 4, DB.orders.length];
  const max = Math.max(...vals, 1);
  return `
  <div class="page-head"><h1>统计报表</h1><span>2026 年 12 月</span></div>
  <div class="grid c4" style="margin-bottom:16px">
    <div class="stat"><div class="k">累计工单</div><div class="v">${total} <small>单</small></div><div class="up">已完成 ${done}</div></div>
    <div class="stat"><div class="k">准时率</div><div class="v">95.2 <small>%</small></div><div class="up">较上月 +2.1</div></div>
    <div class="stat"><div class="k">投诉率</div><div class="v">2.8 <small>%</small></div><div class="up">目标 ≤3%</div></div>
    <div class="stat"><div class="k">补贴金额</div><div class="v">${sub.toFixed(2)} <small>元</small></div><div class="up">预警 ${alerts} 条</div></div>
  </div>
  <div class="grid c2">
    <div class="card">
      <h2>周工单量</h2>
      <div class="bars">
        ${vals.map((v, i) => `<div class="b"><div class="num">${v}</div>
          <div class="bar" style="height:${Math.round(v / max * 120)}px"></div>
          <div class="lbl">${weeks[i]}</div></div>`).join('')}
      </div>
    </div>
    <div class="card">
      <h2>服务项目分布</h2>
      <table>
        <tr><th>项目</th><th>单量</th><th>补贴</th></tr>
        ${SERVICES.slice(0, 5).map(s => {
          const n = DB.orders.filter(o => o.item === s.id).length;
          return `<tr><td>${s.name}</td><td>${n}</td><td>${money(n * s.price * s.subsidy)}</td></tr>`;
        }).join('')}
      </table>
    </div>
  </div>`;
};

/* ---------------- 渲染 ---------------- */
const TITLES = {
  login: '登录', profile: '老人建档', booking: '服务预约',
  progress: '服务进度', review: '评价与投诉', report: '我的数据',
  dispatch: '工单派单', alert: '健康与超时预警', settle: '费用结算与补贴',
};
const USER_TABS = [['booking', '预约', '＋'], ['progress', '进度', '◷'], ['review', '评价', '★'], ['profile', '我的', '☺']];

/* 手机外壳右侧滚动条：与内容区双向同步，可拖动、可点击轨道跳转 */
let dragState = null;

function initPhoneScroll() {
  const screen = document.querySelector('.screen');
  const track = document.querySelector('.phone-scroll');
  if (!screen || !track) return;
  const thumb = track.querySelector('.thumb');

  const sync = () => {
    const max = screen.scrollHeight - screen.clientHeight;
    if (max <= 2) { track.classList.add('hidden'); return; }
    track.classList.remove('hidden');
    const trackH = track.clientHeight;
    const th = Math.max(36, Math.round(trackH * screen.clientHeight / screen.scrollHeight));
    thumb.style.height = th + 'px';
    thumb.style.transform = `translateY(${(screen.scrollTop / max) * (trackH - th)}px)`;
  };

  screen.addEventListener('scroll', sync);
  thumb.addEventListener('mousedown', (e) => {
    dragState = { startY: e.clientY, startTop: screen.scrollTop };
    e.preventDefault();
  });
  track.addEventListener('mousedown', (e) => {
    if (e.target === thumb) return;
    const rect = track.getBoundingClientRect();
    const th = thumb.offsetHeight;
    const p = (e.clientY - rect.top - th / 2) / Math.max(1, rect.height - th);
    screen.scrollTop = p * (screen.scrollHeight - screen.clientHeight);
  });
  sync();
}

document.addEventListener('mousemove', (e) => {
  if (!dragState) return;
  const screen = document.querySelector('.screen');
  const track = document.querySelector('.phone-scroll');
  if (!screen || !track) return;
  const thumb = track.querySelector('.thumb');
  const max = screen.scrollHeight - screen.clientHeight;
  const span = track.clientHeight - thumb.offsetHeight;
  if (span <= 0) return;
  screen.scrollTop = dragState.startTop + (e.clientY - dragState.startY) / span * max;
});

document.addEventListener('mouseup', () => { dragState = null; });

function render() {
  const view = V[route] || V.login;
  $('#roleSwitch').querySelectorAll('button').forEach(b =>
    b.classList.toggle('active', b.dataset.role === role));
  if (role === 'user') {
    document.body.classList.add('user-mode');
    $('#tabBar').style.display = 'none';
    const tabs = ['login', 'report'].includes(route) ? '' : `
      <nav class="tabbar">
        ${USER_TABS.map(([k, t, i]) =>
          `<button data-go="${k}" class="${route === k ? 'active' : ''}"><span class="ico">${i}</span>${t}</button>`).join('')}
      </nav>`;
    $('#app').innerHTML = `
      <div class="phone-wrap">
        <div class="phone-shell">
          <div class="statusbar"><span>9:41</span><span>5G　100%</span></div>
          <div class="appbar">${TITLES[route] || '居家养老服务平台'}
            ${route === 'login' ? '' : `<span class="sub">${DB.elder.name}　${DB.elder.level}</span>`}</div>
          <div class="screen">${view()}</div>
          ${tabs}
        </div>
        <div class="phone-scroll" title="拖动滚动手机内容"><span class="thumb"></span></div>
      </div>`;
  } else {
    document.body.classList.remove('user-mode');
    $('#tabBar').style.display = 'flex';
    paintChrome();
    $('#app').innerHTML = view();
  }
  if (view.bind) view.bind();
  document.querySelectorAll('.tabbar button').forEach(b => b.onclick = () => go(b.dataset.go));
  if (role === 'user') initPhoneScroll();
}

window.addEventListener('hashchange', () => {
  const r = (location.hash || '#/login').replace('#/', '');
  route = V[r] ? r : 'login';
  render();
});

$('#roleSwitch').querySelectorAll('button').forEach(b => b.onclick = () => {
  role = b.dataset.role;
  go(role === 'user' ? 'booking' : 'dispatch');
});

$('#bigFont').onchange = (e) => {
  document.body.classList.toggle('large', e.target.checked);
  localStorage.setItem(KEY + '_big', e.target.checked ? '1' : '0');
};

$('#resetBtn').onclick = () => {
  if (!confirm('重置后本地演示数据（工单、结算、评价）将恢复初始状态，确定？')) return;
  localStorage.removeItem(KEY);
  DB = seed(); save();
  toast('已重置演示数据');
  go('login');
};

if (localStorage.getItem(KEY + '_big') === '1') {
  $('#bigFont').checked = true;
  document.body.classList.add('large');
}

// 截图模式：隐藏演示用控件，使界面更接近正式系统
if (new URLSearchParams(location.search).get('shot') === '1') {
  document.body.classList.add('shot');
}

// 首屏按 URL 中的 hash 渲染，避免直接访问 #/profile 时落到登录页
const qp = new URLSearchParams(location.search);
if (qp.get('role') === 'admin') role = 'admin';
const initial = (location.hash || '#/login').replace('#/', '');
route = V[initial] ? initial : 'login';
if (['dispatch', 'alert', 'settle'].includes(route)) role = 'admin';
render();
// 截图模式：按 scroll 参数滚动手机内容区（用于分屏截图）
if (qp.get('scroll')) {
  const s = document.querySelector('.screen');
  if (s) s.scrollTop = Number(qp.get('scroll'));
}

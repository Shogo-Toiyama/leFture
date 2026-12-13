// Fictional test persona for the space-view prototype (written by Claude, 2026-12-12). No real user data.
// "Ren": an EE/CS student whose core really is a love of CPUs (the "distance 0 is allowed" case: CPU座).
// About one year of stars, generated deterministically so the layout is the same every time.
(() => {
  let s = 20261212;
  const rnd = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  const pick = a => a[Math.floor(rnd() * a.length)];
  const day0 = new Date("2025-12-15T00:00:00Z");
  const dateOf = d => new Date(day0.getTime() + d * 86400000).toISOString().slice(0, 10);

  const courses = {
    arch: ["命令セットとRISCの考え方", "パイプラインとハザード", "分岐予測", "キャッシュの階層", "アウトオブオーダー実行", "メモリの一貫性", "マルチコアと同期", "電力と周波数の壁", "ベクトル命令", "仮想記憶とTLB"],
    logic: ["ブール代数と論理ゲート", "組み合わせ回路", "フリップフロップ", "有限状態機械", "加算器の高速化", "タイミング解析", "FPGAの基礎", "Verilogでの設計"],
    os: ["プロセスとスレッド", "スケジューリング", "ページング", "ファイルシステム", "割り込みとシステムコール", "デッドロック", "仮想化"],
    calc: ["極限と連続性", "微分の応用", "積分の技法", "級数", "多変数関数", "重積分"],
    phys: ["電場とガウスの法則", "電位", "コンデンサ", "電流と抵抗", "磁場", "電磁誘導", "交流回路"],
    writing: ["主張と根拠", "反論の扱い", "段落の組み立て", "引用のしかた", "推敲"],
  };
  const courseName = { arch: "計算機アーキテクチャ", logic: "論理回路", os: "オペレーティングシステム", calc: "微積分", phys: "電磁気学", writing: "アカデミックライティング" };
  const subtopics = ["基本の考え方", "具体例", "よくある誤解", "設計の選択肢", "歴史と背景", "演習の解き方", "応用"];

  const stars = [];
  let id = 0;
  const add = (o) => { o.id = "r" + (id++); stars.push(o); return o.id; };

  // Lecture stars: ~3 lectures a week during terms.
  const terms = [[0, 100], [130, 230], [280, 365]];
  const keys = Object.keys(courses);
  const lectureIds = {};
  for (const [a, b] of terms) {
    const termCourses = [keys[Math.floor(rnd() * 3)], keys[3 + Math.floor(rnd() * 3)], pick(keys)];
    for (let d = a; d < b; d += 2 + Math.floor(rnd() * 2)) {
      const ck = pick(termCourses);
      const t = pick(courses[ck]);
      const n = 2 + Math.floor(rnd() * 5);
      const children = Array.from({ length: n }, () => ({ kind: "topic", strength: null, title: t + "：" + pick(subtopics), quote: "" }));
      const sid = add({ title: courseName[ck] + "｜" + t, desc: courseName[ck] + "の講義。" + t + "を扱った。", source: "lecture", date: dateOf(d), children });
      (lectureIds[ck] = lectureIds[ck] || []).push(sid);
    }
  }

  // Chat stars: personal talk every day or two.
  const K = (kind, strength, title, quote) => ({ kind, strength, title, quote });
  const chatPool = [
    { g: "cpu", title: "ブレッドボードで8ビットCPU", desc: "ブレッドボードで8ビットCPUを組み始めたと話した。", ch: [K("experience", "strong", "配線を全部自分で", "クロックを手で進めるとレジスタが光るんだよ"), K("interest", "strong", "動く瞬間が好き", "命令が一個ずつ動くのが見えるのが最高")] },
    { g: "cpu", title: "分岐予測に感動した", desc: "分岐予測の仕組みを知って、しばらく興奮が止まらなかった。", ch: [K("interest", "strong", "当てにいく設計", "未来を賭けて先に走るってすごくない？")] },
    { g: "cpu", title: "将来はCPUの設計を", desc: "将来はCPUのマイクロアーキテクチャを設計したいと話した。", ch: [K("aspiration", "strong", "設計者になりたい", "いつか自分の設計したコアが誰かのスマホに入ってほしい"), K("value", "medium", "速さより美しさ", "速いだけじゃなくて、構造がきれいなのがいい")] },
    { g: "cpu", title: "ダイ写真を眺める夜", desc: "CPUのダイ写真を眺めて、どこが何をしているか想像していた。", ch: [K("interest", "medium", "ダイ写真", "キャッシュの区画が街みたいに見える")] },
    { g: "cpu", title: "RISC-Vのコアを読んだ", desc: "オープンなRISC-Vのコアのコードを読み始めた。", ch: [K("experience", "medium", "コードを読んだ", "パイプラインの段がコードでそのまま見える"), K("idea", "medium", "自分のコアを作る", "FPGAに自分のコアを載せてみたい")] },
    { g: "cpu", title: "インターンでチップの会社へ", desc: "半導体の会社のインターンに応募したと話した。", ch: [K("aspiration", "strong", "チップの現場へ", "設計の現場を一回見てみたい")] },
    { g: "cpu", title: "授業でパイプラインを説明できた", desc: "友達にパイプラインのハザードを説明できて嬉しかった。", ch: [K("experience", "medium", "説明できた", "図にしたら一発で伝わった")] },
    { g: "cpu", title: "電力の壁が悔しい", desc: "周波数を上げられない電力の壁について、自分ならどうするか考えていた。", ch: [K("idea", "medium", "壁をどう越えるか", "熱をどう逃がすかがこれからの勝負だと思う"), K("value", "medium", "制約が好き", "制約があるほど燃える")] },
    { g: "hands", title: "壊れたラジオを直した", desc: "祖父の古いラジオを分解して直した。", ch: [K("experience", "strong", "ラジオの修理", "コンデンサを替えたら鳴った"), K("trait", "medium", "開けて確かめる", "中を見ないと気が済まない")] },
    { g: "hands", title: "はんだ付けの練習", desc: "はんだ付けがうまくなってきたと話した。", ch: [K("experience", "weak", "はんだ付け", "富士山みたいな形にできた")] },
    { g: "hands", title: "キーボードを自作", desc: "自作キーボードを組んで、配列も自分で決めた。", ch: [K("idea", "medium", "自分の配列", "親指でよく使うキーを集めた"), K("interest", "medium", "道具を自分に合わせる", "道具は自分の手に合わせたい")] },
    { g: "hands", title: "オシロスコープを買った", desc: "中古のオシロスコープを買って、信号を見るのが楽しい。", ch: [K("interest", "strong", "信号が見える", "波形が見えると急に世界がわかる")] },
    { g: "steady", title: "朝のランニング", desc: "毎朝走るのを続けていると話した。", ch: [K("trait", "medium", "続ける力", "雨でも短く走る"), K("value", "weak", "朝の時間", "朝は頭が静か")] },
    { g: "steady", title: "100日続けた", desc: "ランニングが100日続いたと話した。", ch: [K("experience", "strong", "100日", "100日って数字がうれしい")] },
    { g: "steady", title: "小さく区切って進める", desc: "大きな課題を小さく区切って毎日少しずつ進めるのが自分のやり方だと気づいた。", ch: [K("insight", "strong", "区切ると進む", "一日一個なら絶対できる")] },
    { g: "teach", title: "後輩に回路を教えた", desc: "サークルの後輩に回路の基礎を教えた。", ch: [K("experience", "medium", "教えた", "わかった顔を見るのが好き"), K("value", "medium", "わかる瞬間", "人がわかる瞬間に立ち会いたい")] },
    { g: "teach", title: "TAに誘われた", desc: "論理回路のTAに誘われて、やってみたいと思っている。", ch: [K("aspiration", "medium", "TAをやりたい", "自分が苦労したところをちゃんと教えたい")] },
    { g: "teach", title: "図で説明するのが得意", desc: "難しいことを図にして説明するのが得意だと話した。", ch: [K("trait", "strong", "図で考える", "頭の中に図ができるまで落ち着かない")] },
    { g: null, title: "週末の料理", desc: "週末にカレーを作った。", ch: [K("experience", "weak", "カレー", "スパイスから作った")] },
    { g: null, title: "好きな音楽", desc: "最近よく聴いている音楽の話をした。", ch: [K("interest", "weak", "ポストロック", "長い曲が好き")] },
    { g: null, title: "旅行の計画", desc: "春休みに旅行に行く計画を立てていた。", ch: [K("idea", "weak", "旅行", "電車で行けるところまで")] },
    { g: null, title: "テスト前の焦り", desc: "テスト前で焦っていると話した。", ch: [K("experience", "medium", "焦り", "範囲が広すぎる")] },
    { g: null, title: "寝不足", desc: "最近寝不足が続いていると話した。", ch: [K("experience", "weak", "寝不足", "4時間しか寝てない")] },
  ];
  const chatIds = { cpu: [], hands: [], steady: [], teach: [] };
  for (let d = 3; d < 365; d += 1 + Math.floor(rnd() * 2)) {
    const n = rnd() < 0.35 ? 2 : 1;
    for (let k = 0; k < n; k++) {
      const c = pick(chatPool);
      const suffix = rnd() < 0.5 ? "" : pick(["（続き）", "の話", "について", "、また"]);
      const sid = add({ title: c.title + suffix, desc: c.desc, source: "chat", date: dateOf(d), children: c.ch.map(x => ({ ...x })) });
      if (c.g) chatIds[c.g].push(sid);
    }
  }

  const take = (arr, n) => { const out = []; const step = Math.max(1, Math.floor(arr.length / n)); for (let i = 0; i < arr.length && out.length < n; i += step) out.push(arr[i]); return out; };
  const nebulae = [
    { id: "neb-hands", name: "手で確かめる星雲", desc: "開けて、触って、確かめてから納得する。", palette: ["#ffb36b", "#ff7a7a", "#ffe28a"], members: [...take(chatIds.hands, 14), ...take(lectureIds.logic || [], 4)] },
    { id: "neb-steady", name: "こつこつの星雲", desc: "小さく区切って、毎日少しずつ。", palette: ["#7ee0b5", "#5cc8ff", "#c6f68d"], members: take(chatIds.steady, 16) },
    { id: "neb-teach", name: "わかる瞬間の星雲", desc: "人が「わかった」となる瞬間に立ち会いたい。", palette: ["#c99bff", "#ff9bd2", "#8fb6ff"], members: [...take(chatIds.teach, 14), ...take(lectureIds.writing || [], 2)] },
  ];
  const cpuChat = take(chatIds.cpu, 7);
  const constellations = [
    { id: "con-cpu", name: "CPU座", motif: "cpu", theme: "CPUそのものへの愛（設計の美しさに惹かれ、将来それを自分で作りたい）",
      story: "命令が一つずつ流れていく小さな街。いつか自分の設計した街が、誰かのポケットの中で動く。",
      core: cpuChat[2], members: [...cpuChat, ...take(lectureIds.arch || [], 3)] },
  ];
  window.GALAXY_DATA = window.GALAXY_DATA || {};
  window.GALAXY_DATA.sample = { label: "試験用の人物（架空・1年分）", stars, nebulae, constellations };
})();

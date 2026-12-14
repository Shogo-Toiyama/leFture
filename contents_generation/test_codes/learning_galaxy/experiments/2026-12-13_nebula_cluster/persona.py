"""Fictional test persona "Mio" for the nebula experiment (written by Claude, 2026-12-13). No real user data.

Mio: 2nd-year environmental science student, part-time at a cafe, trumpet in the brass band, lives with her family.
Three months of stars (2026-09-01 .. 11-30), written to test plan 06 phase 8:
  (1) do embeddings group chat stars by INNER theme even when each theme is told through different topics?
  (2) do only "stuck" lectures join a nebula, without it turning into a block of one course?
  (3) do nebulae appear one by one over time?
Ground truth: every chat star has a theme (T1..T4) or None (topic-only small talk / study questions).
  T1 nervous in front of people, builds calm by preparing      (spread over the whole period)
  T2 loves helping, cannot say no                              (whole period)
  T3 recovers in nature                                        (whole period)
  T4 compares herself with others and sinks                    (only from October: should appear later)
Some chat stars were born in a thread started from a lecture (ctx = lecture key): the "stuck" mark of plan 6-2.
Lecture courses: ecology (close in topic to T3), psychology (each lecture close in topic to one theme), statistics and
English presentation (close to T1 only through the presentation lectures).

Embedding text = production format "title: <title> | text: <description>" (app/services/chat_stars.py, galaxy_stars.py).

  .venv/bin/python <this> --dry-run   free: counts, token estimate, sample texts
  .venv/bin/python <this> --live      embeds every star with the production _embed (gemini-embedding-2, 768) ->
                                      inputs/persona.json in the same shape as nebula.py fetch (git-ignored, cache)
"""
import argparse
import asyncio
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[4]
W = {"strong": 1.0, "medium": 0.8, "weak": 0.5}

# ------------------------------------------------------------------ lectures: key -> (course, date, title, description)
LECTURES = {
    # ecology (Mon)
    "eco1": ("eco", "09-01", "生態系とエネルギーの流れ", "生産者から消費者・分解者へエネルギーが流れる仕組みと、栄養段階ごとに減っていく理由を学んだ。"),
    "eco2": ("eco", "09-08", "食物網", "食べる・食べられるの関係が網の目のようにつながり、一種が減ると全体に波及することを扱った。"),
    "eco3": ("eco", "09-15", "生物多様性の測り方", "種数・均等度・多様度指数で生き物の多様さを数字にする方法と、その限界を学んだ。"),
    "eco4": ("eco", "09-29", "森林の遷移", "裸地から草原・低木林・森林へと何十年もかけて植生が移り変わる遷移の過程を扱った。"),
    "eco5": ("eco", "10-06", "土壌と分解者", "落ち葉を分解する菌類やミミズが土を作り、栄養を循環させる働きを学んだ。"),
    "eco6": ("eco", "10-13", "水辺の生態系", "川や湿地の生き物と、水の流れや水質が生態系を形づくる仕組みを扱った。"),
    "eco7": ("eco", "10-20", "外来種", "外来種が在来の生き物を追いやる仕組みと、駆除や防除の難しさを学んだ。"),
    "eco8": ("eco", "11-03", "気候変動と生態系", "温暖化で生き物の分布や季節のずれが起きている例と、その影響を扱った。"),
    "eco9": ("eco", "11-17", "都市の緑と生き物", "街路樹や公園など都市の緑が生き物のすみかになり、人の暮らしにも役立つことを学んだ。"),
    "eco10": ("eco", "11-24", "保全の考え方", "保護区の設計や生態系サービスの考え方など、自然を守るための方法を扱った。"),
    # psychology (Wed)
    "psy1": ("psy", "09-03", "記憶の仕組み", "短期記憶と長期記憶の違い、覚えたことを定着させる復習のタイミングを学んだ。"),
    "psy2": ("psy", "09-10", "学習と条件づけ", "古典的条件づけとオペラント条件づけで、行動が学習される仕組みを扱った。"),
    "psy3": ("psy", "09-17", "睡眠と気分", "睡眠不足が気分や判断力に与える影響と、睡眠のリズムの整え方を学んだ。"),
    "psy4": ("psy", "09-24", "ストレスと対処", "ストレスの受け止め方と、問題に向かう対処と気持ちを整える対処の違いを扱った。"),
    "psy5": ("psy", "10-01", "不安の心理学", "不安や緊張が体に起きる仕組みと、それが危険に備える反応であることを学んだ。"),
    "psy6": ("psy", "10-08", "援助行動", "人が人を助ける条件と、助ける側が疲れ切ってしまう共感疲労について扱った。"),
    "psy7": ("psy", "10-15", "動機づけ", "内発的動機づけと外発的動機づけの違いと、やる気が続く条件を学んだ。"),
    "psy8": ("psy", "10-22", "集団と同調", "周りに合わせて意見を変えてしまう同調の実験と、その起きやすい条件を扱った。"),
    "psy9": ("psy", "10-29", "社会的比較", "人が自分を他人と比べて評価する仕組みと、上方比較が落ち込みにつながることを学んだ。"),
    "psy10": ("psy", "11-12", "自己肯定感の研究", "他人の評価に左右されにくい自己肯定感と、それを支える経験について扱った。"),
    # statistics (Thu)
    "stat1": ("stat", "09-04", "記述統計", "平均・中央値・分散・標準偏差でデータの中心とばらつきを表す方法を学んだ。"),
    "stat2": ("stat", "09-11", "確率分布", "二項分布と正規分布の形と、それぞれがどんな現象に当てはまるかを扱った。"),
    "stat3": ("stat", "09-18", "標本と推定", "標本から母集団の平均を推定する考え方と、信頼区間の意味を学んだ。"),
    "stat4": ("stat", "09-25", "仮説検定", "帰無仮説と対立仮説、p値と有意水準を使って判断する手順を扱った。"),
    "stat5": ("stat", "10-02", "t検定", "二つのグループの平均の差をt検定で調べる方法と、対応のある場合の違いを学んだ。"),
    "stat6": ("stat", "10-09", "相関と回帰", "相関係数と回帰直線で二つの変数の関係を表す方法と、相関と因果の違いを扱った。"),
    "stat7": ("stat", "10-16", "分散分析", "三つ以上のグループの平均を比べる分散分析と、その前提条件を学んだ。"),
    "stat8": ("stat", "10-23", "効果量", "有意かどうかだけでなく、差の大きさを効果量で表す意味を扱った。"),
    "stat9": ("stat", "11-06", "ベイズの考え方", "事前の見込みをデータで更新するベイズ推定の考え方を学んだ。"),
    "stat10": ("stat", "11-13", "実験計画", "無作為化や対照群など、結論を信頼できる実験の組み立て方を扱った。"),
    # English presentation (Fri)
    "eng1": ("eng", "09-05", "Presentation Structure", "How to build a talk with an opening, three main points and a closing that repeats the message."),
    "eng2": ("eng", "09-12", "Hooking the Audience", "Ways to start a talk with a question, a story or a surprising number to catch attention."),
    "eng3": ("eng", "09-19", "Designing Slides", "One message per slide, large fonts and fewer words so the audience listens rather than reads."),
    "eng4": ("eng", "10-03", "Voice and Pauses", "Using speed, volume and pauses to sound calm and to stress the key points."),
    "eng5": ("eng", "10-17", "Showing Data", "Choosing the right chart and telling the audience what to see in it."),
    "eng6": ("eng", "10-31", "Handling Questions", "Preparing for likely questions and answering calmly when you do not know."),
    "eng7": ("eng", "11-14", "Storytelling", "Turning facts into a story with a problem, a turning point and a result."),
    "eng8": ("eng", "11-18", "Final Presentation Prep", "Rehearsal plans, timing and a checklist for the final presentation."),
}


def K(kind, strength, title):
    return {"kind": kind, "strength": strength, "title": title}


# ------------------------------------------------------------------ chat stars: (date, theme, ctx lecture, title, description, children)
CHAT = [
    # T1 nervous in front of people, calm through preparation
    ("09-03", "T1", None, "カフェのバイト初日", "カフェのバイト初日で、レジに立つと手が震えたと話した。", [K("experience", "strong", "手が震えた"), K("trait", "medium", "準備しないと不安")]),
    ("09-10", "T1", None, "演奏会のソロを任された", "秋の演奏会でトランペットのソロを任され、うれしいけれど怖いと話した。", [K("aspiration", "medium", "ソロを成功させたい"), K("experience", "strong", "想像するだけでお腹が痛い")]),
    ("09-18", "T1", None, "電話をかけるのが苦手", "病院の予約の電話をかけるのに30分迷い、話すことを紙に書いてからかけたと話した。", [K("trait", "strong", "電話が怖い")]),
    ("09-25", "T1", "eng1", "英語の発表の順番が来る", "英語の発表が来週で、原稿を一言一句覚えないと落ち着かないと話した。", [K("experience", "medium", "もう緊張している"), K("trait", "medium", "丸暗記で安心する")]),
    ("10-02", "T1", "psy5", "緊張は体の準備だった", "不安の講義で、緊張は体が本気を出している反応だと知り、少し楽になったと話した。", [K("insight", "strong", "震えは準備のしるし")]),
    ("10-08", "T1", None, "ソロの練習を録音", "自分のソロを録音して何度も聴き直していて、練習した回数が自信になると話した。", [K("experience", "medium", "録音して聴き直す"), K("trait", "medium", "準備で安心を作る")]),
    ("10-15", "T1", None, "インターンの面接", "インターンの面接で頭が真っ白になり、準備した答えが全部飛んだと話した。", [K("experience", "strong", "頭が真っ白"), K("insight", "medium", "想定外に弱い")]),
    ("10-22", "T1", None, "常連さんとの雑談", "バイトで常連さんとの雑談がうまくできず、帰り道でずっと返し方を考えていたと話した。", [K("trait", "medium", "一人で反省会をする")]),
    ("10-30", "T1", None, "リハーサルのソロ", "演奏会のリハーサルでソロが少しうまくいき、積み重ねを信じようと思ったと話した。", [K("experience", "medium", "少しうまくいった"), K("value", "medium", "積み重ねを信じる")]),
    ("11-06", "T1", None, "演奏会の本番", "本番のソロで最初の音は震えたが、練習した分だけ指が動いて最後まで吹けたと話した。", [K("experience", "strong", "最後まで吹けた"), K("insight", "strong", "準備は裏切らない")]),
    ("11-13", "T1", None, "学科の飲み会", "初対面の人が多い学科の飲み会で話の輪に入れず、早めに帰ったと話した。", [K("experience", "medium", "輪に入れなかった"), K("trait", "medium", "初対面が苦手")]),
    ("11-19", "T1", "eng8", "質問を予想してカードを作る", "英語の最終発表のために、来そうな質問を予想してカードを20枚作ったと話した。", [K("trait", "strong", "想定問答で落ち着く")]),
    ("11-26", "T1", None, "最終発表が終わった", "英語の最終発表で質問にも答えられ、予想していたから落ち着けたと話した。", [K("experience", "strong", "質問に答えられた"), K("insight", "medium", "予想が安心になる")]),
    ("11-29", "T1", None, "次の代の挨拶を頼まれた", "サークルで次の代の挨拶を頼まれ、引き受けるか迷っていると話した。", [K("aspiration", "weak", "やってみたい気もする"), K("trait", "medium", "人前は怖い")]),
    # T2 loves helping, cannot say no
    ("09-06", "T2", None, "弟の宿題を見た", "中学生の弟の数学の宿題を夜遅くまで見て、解けた顔を見るとうれしいと話した。", [K("experience", "medium", "夜遅くまで教えた"), K("value", "medium", "分かる瞬間が見たい")]),
    ("09-14", "T2", None, "友達の引っ越し", "友達の引っ越しを一日手伝い、頼られるとうれしいと話した。", [K("experience", "weak", "筋肉痛"), K("value", "medium", "頼られるのがうれしい")]),
    ("09-21", "T2", None, "シフトを3回代わった", "頼まれてバイトのシフトを3回続けて代わり、嫌と言う前にいいよと言っていると話した。", [K("trait", "strong", "断れない")]),
    ("09-27", "T2", None, "先生の資料整理", "ゼミの先生に資料の整理を頼まれて、週末に引き受けたと話した。", [K("experience", "weak", "週末に作業した")]),
    ("09-29", "T2", None, "部の会計を引き受けた", "誰もやらないので吹奏楽部の会計を引き受けたと話した。", [K("experience", "medium", "会計になった"), K("trait", "medium", "空いた穴を埋める")]),
    ("10-05", "T2", "stat5", "グループ課題をほぼ一人で", "統計のグループ課題で、言うくらいなら自分でやる方が早いと思い、ほとんど一人で仕上げたと話した。", [K("experience", "strong", "一人で仕上げた"), K("value", "medium", "不公平でも言えない")]),
    ("10-12", "T2", "psy6", "手伝いすぎも疲れの元", "援助行動の講義で、助ける側が疲れ切ってしまう話を聞き、自分のことかもと思ったと話した。", [K("insight", "strong", "自分のことかも")]),
    ("10-19", "T2", None, "夜中まで友達の相談", "友達の恋愛相談に夜中の2時まで付き合い、話を聞くのは大事だと思っていると話した。", [K("experience", "medium", "夜中まで聞いた"), K("value", "strong", "話を聞くことは大事")]),
    ("10-27", "T2", None, "頼まれごとでレポートが遅れた", "人の頼まれごとを先にして、自分のレポートが遅れたと話した。", [K("experience", "strong", "自分のことが遅れた"), K("insight", "medium", "自分を後回しにしている")]),
    ("11-03", "T2", None, "初めて断れた", "バイトのシフト交代を初めて断れて、次の日も普通に話しかけてもらえたと話した。", [K("experience", "strong", "断れた"), K("insight", "strong", "断っても嫌われない")]),
    ("11-09", "T2", None, "川の清掃ボランティア", "地域の川の清掃ボランティアに参加し、ありがとうと言われてうれしかったと話した。", [K("experience", "medium", "清掃に参加した"), K("value", "medium", "誰かの役に立ちたい")]),
    ("11-16", "T2", None, "後輩の練習に付き合った", "後輩のトランペットの練習に付き合い、上達していくのがうれしいと話した。", [K("experience", "medium", "練習を見た"), K("value", "medium", "人の成長がうれしい")]),
    ("11-22", "T2", None, "手伝う範囲を決めたい", "手伝うのは好きだけれど、どこまでやるかの線を自分で決めたいと話した。", [K("aspiration", "medium", "線を引きたい"), K("insight", "medium", "全部は引き受けられない")]),
    ("11-27", "T2", None, "家族の夕飯を作る", "母が忙しいので、週に3回家族の夕飯を作っていると話した。", [K("experience", "medium", "夕飯を作る"), K("trait", "weak", "家のことを引き受ける")]),
    # T3 recovers in nature
    ("09-02", "T3", None, "ベランダのバジル", "ベランダでバジルを育て始め、毎朝見るのが楽しみだと話した。", [K("experience", "medium", "育て始めた"), K("interest", "medium", "毎朝の楽しみ")]),
    ("09-08", "T3", None, "川沿いの夜の散歩", "疲れた日は夜に川沿いを歩くと、水の音で頭が静かになると話した。", [K("trait", "strong", "歩くと戻る")]),
    ("09-13", "T3", None, "高尾山に登った", "友達と高尾山に登り、頂上で何も考えずにいられたと話した。", [K("experience", "strong", "頂上でぼんやりした"), K("value", "medium", "何も考えない時間")]),
    ("09-20", "T3", None, "雲を眺める", "授業の合間に空の雲を眺めるのが好きだと話した。", [K("interest", "medium", "雲を見る"), K("trait", "weak", "ぼーっとする時間が要る")]),
    ("09-30", "T3", "eco4", "森は時間をかけて戻る", "森林の遷移の講義で、森が何十年もかけて戻ると知り、焦らなくていいと思えたと話した。", [K("interest", "strong", "遷移に感動した"), K("insight", "medium", "時間をかけて戻る")]),
    ("10-07", "T3", None, "しんどい週は公園で寝転ぶ", "レポートが重なった週、昼休みに公園で寝転んだら持ち直したと話した。", [K("experience", "medium", "公園で寝転んだ"), K("insight", "strong", "外に出ると回復する")]),
    ("10-14", "T3", None, "湖のキャンプ", "家族で湖のキャンプに行き、焚き火をずっと見ていたと話した。", [K("experience", "strong", "焚き火を見ていた"), K("value", "medium", "火と水の音が好き")]),
    ("10-21", "T3", None, "観葉植物を増やした", "部屋に観葉植物を3つ増やしたと話した。", [K("experience", "weak", "植物を増やした"), K("interest", "medium", "緑のある部屋")]),
    ("10-28", "T3", None, "雨が続くと沈む", "雨が続くと外に出られず、気分が沈むと話した。", [K("trait", "medium", "天気で気分が変わる")]),
    ("11-04", "T3", None, "一人で紅葉を見に", "一人で電車に乗って紅葉を見に行き、誰にも話しかけられない山が好きだと話した。", [K("experience", "medium", "紅葉を見た"), K("value", "strong", "一人で自然の中にいる時間")]),
    ("11-11", "T3", None, "バジルが枯れた", "寒くなってバジルが枯れ、少し寂しいと話した。", [K("experience", "weak", "枯れて寂しい")]),
    ("11-17", "T3", None, "朝の散歩を始めた", "落ち込みやすい時期なので、朝に15分歩くことにしたと話した。", [K("aspiration", "medium", "朝歩く"), K("insight", "medium", "歩くと整う")]),
    ("11-24", "T3", "eco9", "近所の木の名前", "都市の緑の講義を受けて、近所の公園の木の名前を調べたくなったと話した。", [K("interest", "medium", "木の名前を知りたい")]),
    ("11-30", "T3", None, "星を見に行きたい", "冬休みに星がきれいな所へ行きたいと話した。", [K("aspiration", "weak", "星空を見に行く")]),
    # T4 compares herself with others (from October only)
    ("10-04", "T4", None, "友達のインターン合格", "友達が有名企業のインターンに受かり、おめでとうと言いながら胸が痛かったと話した。", [K("experience", "strong", "素直に喜べなかった"), K("trait", "strong", "人と比べてしまう")]),
    ("10-16", "T4", None, "夜にSNSを見て落ち込む", "夜にSNSを見ると、みんながすごく見えて落ち込むと話した。", [K("trait", "medium", "SNSで落ち込む"), K("experience", "medium", "眠れなくなる")]),
    ("10-24", "T4", None, "成績を見せ合った", "友達と成績を見せ合い、自分だけ低くて恥ずかしかったと話した。", [K("experience", "medium", "恥ずかしかった")]),
    ("10-31", "T4", "psy9", "上ばかり見ると苦しい", "社会的比較の講義で、上ばかり見ると苦しくなると知り、自分のことだと思ったと話した。", [K("insight", "strong", "上ばかり見ていた")]),
    ("11-02", "T4", None, "弟のほうが要領がいい", "弟のほうが要領がいいと親に言われ、もやもやしたと話した。", [K("experience", "medium", "もやもやした"), K("trait", "medium", "比べられるのがつらい")]),
    ("11-08", "T4", None, "同期のトランペットがうまい", "同期のほうがトランペットがうまくて、練習に行きたくなかったと話した。", [K("experience", "medium", "行きたくなかった")]),
    ("11-12", "T4", None, "SNSのアプリを消した", "寝る前にSNSを見ないように、アプリを消したと話した。", [K("experience", "medium", "アプリを消した"), K("insight", "medium", "比べる材料を減らす")]),
    ("11-15", "T4", None, "半年前の自分と比べる", "人ではなく半年前の自分と比べることにしたと話した。", [K("insight", "strong", "比べる相手を変える"), K("value", "medium", "自分の歩幅")]),
    ("11-20", "T4", "psy10", "人の評価に頼らない自信", "自己肯定感の講義で、他人の評価に頼らない自信の話を聞いたと話した。", [K("insight", "medium", "評価に頼らない")]),
    ("11-23", "T4", None, "友達の留学に焦る", "友達が留学すると聞き、自分は何もしていないと焦ったと話した。", [K("experience", "strong", "焦った"), K("trait", "medium", "置いていかれる気がする")]),
    ("11-26", "T4", None, "できたことノート", "寝る前に、今日できたことを3つ書くようにしたと話した。", [K("experience", "medium", "3つ書く"), K("aspiration", "medium", "自分を認めたい")]),
    ("11-28", "T4", None, "比べるのが少し減った", "最近は人と比べることが少し減ったと話した。", [K("insight", "medium", "少し減った")]),
    # None: study questions (often from a lecture thread) and small talk
    ("09-09", None, "stat1", "標準偏差の意味", "標準偏差が何を表しているのか、例で説明してほしいと聞いた。", [K("interest", "weak", "ばらつきの意味")]),
    ("09-16", None, None, "好きなアニメの新シーズン", "好きなアニメの新シーズンが始まったと話した。", [K("interest", "weak", "新シーズン")]),
    ("09-19", None, "psy1", "記憶術を試したい", "記憶の講義を受けて、試験勉強に使える記憶術を試したいと話した。", [K("idea", "weak", "記憶術")]),
    ("09-24", None, None, "カフェの新メニュー", "バイト先のカフェに秋の新メニューが出たと話した。", [K("experience", "weak", "新メニュー")]),
    ("10-01", None, "eco2", "食物網の図の描き方", "食物網のレポートで、矢印の向きをどう描けばいいか聞いた。", [K("interest", "weak", "矢印の向き")]),
    ("10-04", None, "stat5", "t検定の使い分け", "対応のあるt検定とないt検定の使い分けを聞いた。", [K("interest", "weak", "使い分け")]),
    ("10-09", None, "stat4", "p値がよく分からない", "p値が何の確率なのかがよく分からないと聞いた。", [K("experience", "medium", "混乱している")]),
    ("10-10", None, "psy2", "条件づけの身近な例", "条件づけの身近な例を知りたいと聞いた。", [K("interest", "weak", "身近な例")]),
    ("10-11", None, None, "映画を見た", "週末に友達と映画を見に行ったと話した。", [K("experience", "weak", "映画")]),
    ("10-18", None, "stat6", "回帰のレポートの書き方", "回帰分析の結果をレポートにどう書くかを聞いた。", [K("interest", "weak", "書き方")]),
    ("10-23", None, "eco7", "外来種の身近な例", "外来種の身近な例を知りたいと聞いた。", [K("interest", "weak", "身近な外来種")]),
    ("10-26", None, None, "ハロウィンの仮装", "ハロウィンに友達と仮装する計画を話した。", [K("idea", "weak", "仮装")]),
    ("10-29", None, "stat8", "効果量って何", "有意なのに効果量が小さいとはどういうことかを聞いた。", [K("interest", "weak", "効果量")]),
    ("11-01", None, "stat7", "分散分析の前提", "分散分析の前提条件を確かめる方法を聞いた。", [K("interest", "weak", "前提条件")]),
    ("11-05", None, None, "新しいスマホ", "新しいスマホに機種変更したと話した。", [K("experience", "weak", "機種変更")]),
    ("11-10", None, "eco3", "多様度指数の計算", "多様度指数の計算方法を例で教えてほしいと聞いた。", [K("interest", "weak", "計算方法")]),
    ("11-14", None, "eng3", "スライドのフォント", "英語のスライドで読みやすいフォントを聞いた。", [K("interest", "weak", "フォント")]),
    ("11-18", None, None, "期末の日程", "期末試験の日程が出て、詰まっていると話した。", [K("experience", "weak", "日程が詰まっている")]),
    ("11-21", None, "stat9", "ベイズの直感的な意味", "ベイズの考え方を直感的に説明してほしいと聞いた。", [K("interest", "weak", "直感的な説明")]),
    ("11-25", None, None, "クリスマスの予定", "クリスマスに家族で出かける予定を話した。", [K("idea", "weak", "家族で出かける")]),
]


def build():
    stars = []
    for key, (course, md, title, desc) in LECTURES.items():
        stars.append({"id": f"L-{key}", "title": title, "desc": desc, "source": "lecture", "day": f"2026-{md}", "w": 0.8,
                      "kids": [], "context_lecture": None, "lecture": key, "course": course, "theme": None})
    for i, (md, theme, ctx, title, desc, kids) in enumerate(CHAT):
        assert ctx is None or LECTURES[ctx][1] <= md, (title, ctx)
        stars.append({"id": f"C-{i:03d}", "title": title, "desc": desc, "source": "chat", "day": f"2026-{md}",
                      "w": max(W[k["strength"]] for k in kids), "kids": [f'{k["kind"]}:{k["strength"]}:{k["title"]}' for k in kids],
                      "context_lecture": ctx, "lecture": None, "course": None, "theme": theme})
    return sorted(stars, key=lambda s: s["day"])


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--dry-run", action="store_true"); ap.add_argument("--live", action="store_true")
    a = ap.parse_args()
    stars = build()
    texts = [f"title: {s['title']} | text: {s['desc']}" for s in stars]
    chars = sum(len(t) for t in texts)
    from collections import Counter
    print("stars:", Counter(s["source"] for s in stars), "themes:", Counter(s["theme"] for s in stars if s["source"] == "chat"))
    print(f"embedding input ~{chars} chars, est. ~{int(chars * 1.0)} tokens (JP ~1 token/char, upper bound) -> ${chars * 0.20 / 1e6:.5f} at $0.20/M")
    print("sample:", texts[0], "|", texts[-1])
    if not a.live:
        return
    sys.path.insert(0, str(ROOT / "lefture_backend"))
    from dotenv import load_dotenv
    load_dotenv(ROOT / "lefture_backend" / ".env")
    from app.services.knowledge_index import KNOWLEDGE_EMBEDDING_MODEL, _embed
    async def embed_all():
        vecs, tokens = [], 0
        for i in range(0, len(texts), 50):  # small batches: the API caps how many inputs one request may carry
            v, t = await _embed(texts[i:i + 50]); vecs += v; tokens += t
        return vecs, tokens
    vecs, tokens = asyncio.run(embed_all())
    assert len(vecs) == len(stars) and len(vecs[0]) == 768, (len(vecs), len(vecs[0]))
    for s, v in zip(stars, vecs):
        s["emb"] = v
    out = HERE / "inputs" / "persona.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(json.dumps({"user": "persona", "since": "2026-09-01", "model": KNOWLEDGE_EMBEDDING_MODEL, "stars": stars}, ensure_ascii=False), encoding="utf-8")
    print(f"wrote {out.name}: {len(stars)} stars, {tokens} tokens, cost ${tokens * 0.20 / 1e6:.6f}")


if __name__ == "__main__":
    main()

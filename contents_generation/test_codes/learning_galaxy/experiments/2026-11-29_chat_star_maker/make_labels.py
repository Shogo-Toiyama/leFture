"""
ステップ0: メッセージごとの「星が生まれるか」のラベル(正解の目安)。Claude が inputs/messages.json の481件を1件ずつ読んで付けた。
1人(開発者)・1ラベラー(Claude)なので、開発者の抜き取り確認が要る。判断が割れたものは B にした。
  Y = 本人の内面(経験・性格・価値観・興味・アイデア・目標・気づき)がはっきり出ている
  B = 内面の気配はあるが弱い(感想・軽い好奇心・一言の気持ち・作業の中の自負など)
  N = 作業・質問・確認・雑談・調べ物。宿題の問題解き、環境構築、「次へ」、授業の確認はここ
番号は messages.json の並び順(0 始まり)。ここにはメッセージ本文は入れない。
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
# 番号: (ラベル, 主に当てはまりそうな子の種類 or 理由の一言)
Y = {
    2: "interest, aspiration (創作好き・CSが合うか迷う)", 3: "insight, aspiration (ものを作りたい・気づき)",
    30: "value (宗教に誘われてどうするかの相談)", 62: "trait (最近怠惰)", 63: "experience, trait (受験期〜今、自責)",
    80: "trait (先延ばし癖)", 81: "trait (対処法が効かない)", 82: "experience (論文5本の小テストを頑張った一日)",
    84: "insight (余裕があると心も安定)", 117: "idea, experience (ワークショップ用の変換アプリ)",
    144: "trait, insight (ダラダラするほど自己否定)", 145: "experience, trait (テスト勉強を始められない日)",
    222: "aspiration, value (大企業の歯車より自分が作りたい)", 223: "aspiration (スタートアップ)",
    225: "interest, trait (ものづくり、起業への不安)", 226: "aspiration, idea (lefture に込めた本当にしたいこと)",
    227: "aspiration (PM職など進路)", 228: "aspiration (プロダクトエンジニア)",
    278: "experience (テスト・宿題・ワークショップが重なる)", 478: "experience, trait (インターンの返事が来ない不安)",
    479: "trait (応募への不安)",
}
B = {
    5: "interest? (アイアンマンがカッコいい)", 6: "同上(重複送信)", 20: "curiosity (デジタルのまま送れないか)",
    24: "experience (宗教の人に会った。軽い)", 34: "insight (弱い)", 36: "insight (池のイメージ)",
    53: "curiosity (P波の連想)", 69: "feeling (長すぎて励まして)", 77: "experience (自力でできた)",
    78: "feeling (論文5本)", 79: "feeling (読み方が分からない)", 83: "trait? (今夜寝て明日にするか)",
    116: "idea? (HTMLをReactに)", 216: "experience (テストが終わった)", 224: "curiosity (進路の決まり方)",
    236: "curiosity (なぜ4-5にしたのか)", 248: "curiosity (毎回思うこと)", 277: "feeling (頑張っている)",
    279: "experience (締切が重なる)", 339: "insight? (Go の設計思想への自分の見方)",
    437: "experience (触った言語が少ない)",
}
n = len(json.load(open(HERE / "inputs" / "messages.json")))
msgs = json.load(open(HERE / "inputs" / "messages.json"))
labels = []
for i, m in enumerate(msgs):
    lab = "Y" if i in Y else "B" if i in B else "N"
    labels.append({"idx": i, "message_id": m["message_id"], "label": lab, "note": Y.get(i) or B.get(i) or ""})
(HERE / "labels.json").write_text(json.dumps(labels, ensure_ascii=False, indent=1))
print(n, "messages:", {k: sum(1 for l in labels if l["label"] == k) for k in "YBN"})

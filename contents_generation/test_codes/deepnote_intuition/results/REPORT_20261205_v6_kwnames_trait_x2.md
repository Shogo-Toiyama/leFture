# v6 + keyword names only, Rust trait slice, 2 runs (2026-12-05)

Runs: A `20261205_212634_run_v6_kwnames_trait` ($0.002619, 16.2 s, out 3,435 tok),
      B `20261205_212656_run_v6_kwnames_trait` ($0.002736, 17.3 s, out 3,669 tok). Input 9,013 tok, finish=stop.
Experiment total: $0.022231 (9 calls).

## Across v5 (2 runs) and v6 (2 runs)
| item | v5 A | v5 B | v6 A | v6 B |
|---|---|---|---|---|
| headings all Japanese | yes | yes | yes | yes |
| three options (s268) | no (and claims "2種類") | yes | yes | yes |
| lecture/class mentions | 3 | 4 | 1 (「講義の流れに沿って作った」) | 1 (「講義では "subclassic inheritance" と呼ばれていました」) |
| 「犬の代わりに」 mistranslation | no | no | no | yes |
| Fido (grass, toilet water) | yes | yes | no | no |
| unsupported claim | — | 「使える場所を保証」 | takeaway 「同じインターフェースを使える場面で安全に使えます」 cited to s260-267 | 「この順番にはよい点があります…独立に書けます」 |
| distortion in the context part (s248-267) | — | — | 「子は親のすべてのメソッドを使えると期待されます」 (the function expects it, not the child) | 「その結果として…必ず呼べるとは限りません」 (wrong causal link) |

## Reading
- Three options kept 2/2 and meta-language down from 3-4 to 1 per note: consistent with the FINAL CHECK
  "nothing added" / "self-contained" items and the de-lecturer-ized content section (n=2).
- Not solved: claims beyond the transcript still appear in both runs (converse of s266-267, benefits of the order).
- Recurring in both: the context lines s248-267 (outside the topic range) get a full section and are re-explained
  with distortions. "Transcript Scope" says context is for brief reference only; production topic 2 does the same.
- Fido dropped in both v6 runs (present in both v5 runs). n=2; may be noise or a side effect of "nothing added".
- 「subclassic」 is an ASR error for "subclass" (s268); B quoted it as the lecture's term.

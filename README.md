# はがきの宛名印刷

同じ住所録から、国内宛て（縦書き・横書き）と[海外宛て](#海外宛ての年賀はがき)の宛名印刷用 PDF を作成できます。宛先 1 件につき 1 ページです。

[sender-example.txt](sender-example.txt) は差出人の記入例です。[address-example.csv](address-example.csv) には、同じ宛先を日本語と英語で記入した 3 件のレコードがあります。実際に印刷するときは、住所録を `address.csv`、差出人情報を `sender.txt` にコピーして内容を差し替えてください。プロジェクト直下のこの 2 ファイルは Git の管理対象外です。

国内宛ての用紙は縦向きのはがき（100 × 148 mm）です。宛先と差出人の郵便番号は、[はがきのスキャン画像](scan.png) にある印刷済みの枠に合わせて配置されます。印刷時は用紙サイズを「はがき」または同じ寸法のユーザー定義サイズにし、倍率を **100%（実際のサイズ）** に設定してください。

## 印刷見本

3 枚とも、[sender-example.txt](sender-example.txt) の氏名・住所・郵便番号を宛先と差出人の両方に使い、はがきのスキャン画像に重ねています。国内の横書きでは差出人住所の上に、海外用では `JAPAN` の下に、同じ手書き風のロゴを配置しています。海外用の氏名はローマ字、住所は英語で表記しています。各画像をクリックすると拡大できます。

| 国内・縦書き | 国内・横書き | 国際郵便・英文住所 |
| :---: | :---: | :---: |
| [<img src="doc/postcard-vertical.png" width="180" alt="宛先と差出人の住所・氏名を縦書きにしたはがき">](doc/postcard-vertical.png) | [<img src="doc/postcard-horizontal.png" width="180" alt="同じ宛先と差出人を横書きにしたはがき">](doc/postcard-horizontal.png) | [<img src="doc/postcard-international.png" width="266" alt="同じ住所を英語で表記し、FROM の次の行に差出人名を印刷したはがき">](doc/postcard-international.png) |
| [縦書きの TeX ソース](doc/postcard-vertical.tex) | [横書きの TeX ソース](doc/postcard-horizontal.tex) | [海外用の TeX ソース](doc/postcard-international.tex) |

見本を再現するには、`doc` ディレクトリで対応する TeX ファイルを LuaLaTeX でコンパイルしてください（例：`lualatex postcard-vertical.tex`）。

## 住所録から一括生成する

LuaLaTeX、LuaTeX-ja、原ノ味フォント（Harano Aji）、Fandol フォントを含む TeX Live をインストールし、端末で `lualatex` を実行できるようにしてください。プロジェクトのディレクトリで PowerShell 5.1 以降を開き、[atena.ps1](atena.ps1) を実行します。`-Layout` で縦書きか横書きを選びます。

```powershell
.\atena.ps1 -Layout vertical
.\atena.ps1 -Layout horizontal
```

| レイアウト | レイアウトパッケージ | 全宛先をまとめた TeX ファイル | 印刷用 PDF |
| --- | --- | --- | --- |
| 縦書き | [postcard-vertical.sty](postcard-vertical.sty) | `postcard-vertical-print.tex` | `postcard-vertical-print.pdf` |
| 横書き | [postcard-horizontal.sty](postcard-horizontal.sty) | `postcard-horizontal-print.tex` | `postcard-horizontal-print.pdf` |

`-CsvPath` で住所録を、`-SenderPath` で差出人ファイルを指定できます。次の例では、サンプルデータから TeX ファイルだけを生成します。`-TexOnly` を省くと PDF まで生成します。

```powershell
.\atena.ps1 -Layout vertical -CsvPath .\address-example.csv -SenderPath .\sender-example.txt -TexOnly
.\atena.ps1 -Layout horizontal -CsvPath .\address-example.csv -SenderPath .\sender-example.txt -TexOnly
```

## 住所録 CSV の書き方

スクリプトは、次の形式で記入された住所録を読み込みます。文字コードは UTF-8（BOM の有無は任意）、区切り文字は半角コンマです。先頭行には以下の列名をそれぞれ 1 回ずつ記入し、2 行目以降には列の並びに合わせて宛先を 1 件以上記入してください。任意の項目は空欄にできます。

```csv
氏,名,敬称,名2,敬称2,会社,部署,役職,郵便番号,住所1,住所2
田所,浩二,様,,,,,,191-9810,東京都千代田区千代田1-1,114棟514号室
```

| 列名 | 記入方法 |
| --- | --- |
| 郵便番号 | 半角・全角の数字で最大 7 桁。空欄でも構いません。`1919810`、`191-9810`、`〒191-9810` のいずれの形式でも入力できます。数字は左端の枠から順に入り、たとえば `191` なら右の 4 枠が空きます。表計算ソフトで編集する場合は、先頭のゼロを保持するため、列の表示形式を文字列にしてください。 |
| 住所1、住所2 | 住所1 には町名・番地までの住所を、住所2 には建物名・棟・部屋番号などを記入します。住所2 は省略できます。住所に改行を入れると、縦書きでは次の列に、横書きでは次の行に移ります。 |
| 氏、名、敬称 | 「田所」「浩二」「様」のように、姓・名・敬称を別々に記入します。敬称は宛先に合わせてください。氏・名・会社のうち少なくとも 1 項目を記入してください。 |
| 名2、敬称2 | 同じ姓の方を連名にするときに、2 人目の名と敬称を記入します。宛先が 1 人の場合は空欄にします。 |
| 会社、部署、役職 | 会社名・部署名・役職名を記入します。いずれも省略できます。 |

半角コンマ、ダブルクォート、改行を含む項目は、項目全体をダブルクォート（`"`）で囲みます。項目の中のダブルクォートは 2 個続けて `""` と書きます。

国内・海外とも、連続する半角英数字はひと続きで印刷します。長さは入力時に検査しません。PDF を見て途中で分けたい場合は、CSV の引用符内で改行するか、TeX の住所に `\PostcardBreak{}` を入れてください。

住所や氏名には、印刷したい文字をそのまま入力してください。番地は `1-1`、棟・部屋番号は `114棟514号室` のように書けます。地名や氏名の漢字も元の表記のまま記入します。CSV 内の `&`、`%`、`#` など、TeX で特別な意味を持つ文字はスクリプトが自動でエスケープします。

縦書きでは、連続する半角英数字（A–Z、a–z、0–9）をひとまとまりの**縦中横**として左から右に組みます。`114棟514号室` では `114` と `514` がそれぞれ縦中横になります。宛先・差出人の住所に `1-1` と入力すると、ハイフンは全角の `－`（U+FF0D）になり、その前後に数字が 1 字ずつ入ります。各まとまりはその項目の文字サイズと自然な幅のまま、列の中央に配置されます。列幅を超えると左右にはみ出し、隣の文字に重なることがあります。横書きでは、入力した文字を左から右に組みます。

## 差出人の設定

スクリプトと同じディレクトリに、UTF-8（BOM の有無は任意）のテキストファイル `sender.txt` を置き、次の順に 4 行で記入します。

1. 郵便番号（住所録 CSV と同じ形式）
2. 住所1
3. 住所2
4. 氏名

省略する項目の行は空行として残してください。たとえば住所2 を省く場合は 3 行目を空け、氏名は 4 行目に書きます。

スクリプトはこの 4 項目を 1 つの `\postcardsender` 命令として `postcard-*-print.tex` に書き込みます。差出人は全ページ共通です。どちらのテンプレートも初期状態では差出人欄が空欄なので、差出人を手書きする場合は `sender.txt` を省略できます。

## はがきを 1 枚だけ作成する

```latex
\documentclass{article}
\usepackage{postcard-vertical}
\postcardsender{1919810}{東京都千代田区千代田1-1}{114棟514号室}{田所　浩二}
\begin{document}
\postcardvertical{1919810}{東京都千代田区千代田1-1}{114棟514号室}{田所}{浩二}{様}
\end{document}
```

`\postcardvertical` の 6 個の必須引数は、順に郵便番号・住所1・住所2・氏・名・敬称です。空欄の項目には `{}` を残します。会社名・部署・役職には `company`・`department`・`title`、連名の 2 人目の名と敬称には `givenII`・`honorII` を使い、命令直後の角括弧に `[キー={値},キー={値}]` の形で指定します。テンプレートを直接使うときは、郵便番号に数字だけを最大 7 桁まで指定します。空欄でも構いません。住所に `\PostcardBreak{}` を入れると、その位置で列または行を変えられます。横書きでは `\usepackage{postcard-horizontal}` と指定し、同じ引数で `\postcardhorizontal` を使います。

差出人はパッケージを読み込んだ後に `\postcardsender{郵便番号}{住所1}{住所2}{氏名}` と指定します。試し刷りで位置がずれた場合は、 `\setlength{\postcardOffsetX}{1mm}` や `\setlength{\postcardOffsetY}{1mm}` を指定して印刷位置を調整できます。正の値を指定すると、X は右へ、Y は下へ移動します。

`\postcardsender[画像ファイル][幅,高さ][位置]{郵便番号}{住所1}{住所2}{氏名}` で、横書きの差出人欄に PNG または SVG を配置できます。位置は `top`（既定）または `right` です。幅と高さには mm 単位の正の数値を、単位を付けずに指定します。たとえば `[45,14]` は幅 45 mm、高さ 14 mm を上限とします。画像は縦横比を保ち、指定寸法とそのページの空きの両方に収まります。寸法を省いて右に置くときは、画像の後に `[][right]` と書きます。縦書きでは画像・寸法・位置の指定を無視します。後のページで画像を外すには、角括弧を省いて `\postcardsender` をもう一度指定してください。

- `top` は差出人住所のすぐ上に画像を左ぞろえで配置します。幅は 81 mm までで、左側の年賀表示にかかる縦長の画像はその下に収めます。
- `right` は差出人の住所・氏名の右に画像を配置します。画像に使える幅は、住所・氏名を組んだ後の右側の空き幅で決まります。長い行は必要に応じて折り返すか縮小します。

宛先の役職・氏名・敬称（連名を含む）は、宛先住所・会社名・部署名の下端と、差出人の文字・画像の上端との間で上下中央に配置します。差出人住所の最終行と差出人氏名の間隔は 0.8 mm です。

```latex
% 住所の上に、最大 45 × 14 mm で配置
\postcardsender[doc/logo-example.png][45,14]{1919810}{東京都千代田区千代田1-1}{114棟514号室}{田所　浩二}

% 住所・氏名の右に、空きに合わせて配置
\postcardsender[doc/logo-example.png][][right]{1919810}{東京都千代田区千代田1-1}{114棟514号室}{田所　浩二}
```

住所録から作る場合は、`-SenderImage` で画像を、`-SenderImageBox` で任意の寸法を指定します。右に置くときは `-SenderImagePosition right` を加えてください。SVG を使うときは Inkscape の `inkscape` コマンドを PATH に追加してください。生成した TeX を再コンパイルするには、同時に出力される画像を同じディレクトリに置き、SVG の場合は LuaLaTeX に `-shell-escape` を付けます。

```powershell
.\atena.ps1 -Layout horizontal -SenderImage .\doc\logo-example.png -SenderImageBox '45,14'
```

## 海外宛ての年賀はがき

[atena-international.ps1](atena-international.ps1) は `address.csv` から `postcard-international-print.tex` と `postcard-international-print.pdf` を生成します。宛先の国名は全ページ共通で、既定値は印刷見本と同じ `JAPAN` です。別の国へ送るときは `-Country 'CANADA'` のように指定します。

```powershell
.\atena-international.ps1
```

はがきの宛名面を縦向きから時計回りに 90° 回し、料額印面が右上、お年玉くじが左端に来る向きで印刷します。用紙は **横向きのはがき（148 × 100 mm）、倍率は 100%** です。赤い `POSTCARD` は上部中央、差出人は左上に配置します。左下の航空郵便ラベルと右下の宛先欄は下端をそろえ、宛先の行が増えると上に伸びます。用紙左端からくじ番号の赤い地紋までの距離を基準に、`POSTCARD` の上余白と、ラベル・宛先欄の下余白をともに 4.4 mm にしています。追加の切手は文字にかからない余白に貼ってください。[日本郵便「日本の年賀状を送ってみよう」](https://www.post.japanpost.jp/int/ems/greeting/situation/newyear.html)

航空郵便ラベルは、30 × 11.1 mm の長方形に「BY AIR MAIL 航空」と「PAR AVION」を白文字で組んでいます。試し刷りで背景色を調整するには、[postcard-international.sty](postcard-international.sty) 冒頭の `\definecolor{airmailBlue}{HTML}{6FC7EB}` の末尾 6 桁を好みの RGB 値（`#` なし）に変更し、再コンパイルしてください。

宛先の先頭には `To JAPAN` のように、`To` に続けて国名を赤い太字・下線付きで印刷します。`-Country ''` と空文字列を指定すると、見出しは `To` だけになります。その下に、CSV の「氏・名・敬称」「郵便番号」「住所1」「住所2」が順に入ります。郵便番号は先頭のゼロも含めて入力どおりに印刷されます。

氏と名の両方を指定すると、その間に半角スペースが 1 つ入ります。氏名を続けて印刷するには、「田所浩二」のように氏か名のどちらか一方にまとめて記入し、もう一方を空欄にします。

差出人欄には、上から `FROM`、差出人の氏名・住所、`JAPAN`、ロゴの順に印刷されます。`-FromText` は入力した位置で改行し、`-FromImage` は `JAPAN` の下に置く PNG または SVG を指定します。`-FromImageBox '45,14'` を加えると、縦横比を保ったまま画像の幅を 45 mm、高さを 14 mm までにできます。いずれも省略できます。

画像は差出人欄の左端（用紙左端から 31 mm）から、料額印面の左端（116.2 mm）の 3 mm 手前まで、最大 82.2 mm の幅に収めます。年賀表示はこの幅の基準に含めません。高さはページごとに、`JAPAN` から宛先欄または航空郵便ラベルのうち上にある方までの空きから、画像の上に 1.5 mm、下に 2 mm の間隔を引いて決めます。本文でこの空間を使い切ったページでは、画像を省略します。

```powershell
$from = @'
Koji Tadokoro
Room 514, Bldg. 114
1-1 Chiyoda, Chiyoda-ku
Tokyo 191-9810
'@
.\atena-international.ps1 -CsvPath .\address-example.csv -FromText $from -FromImage .\doc\logo-example.png
```

SVG を使うときは [Inkscape](https://inkscape.org/) をインストールし、PowerShell から `inkscape --version` を実行できるようにして、`-FromImage .\signature.svg` と指定します。テンプレートは `\includesvg` で SVG を読み込みます。スクリプトは SVG を指定したときだけ LuaLaTeX に `-shell-escape` を渡し、Inkscape が図形をベクターのまま PDF に変換します。PNG は LuaLaTeX が直接読み込みます。

1 枚ずつ組む場合は、`\usepackage{postcard-international}` を読み込み、`\postcardfrom[画像ファイル][幅,高さ]{差出人の氏名・住所}[宛先の国名]` で差出人と宛先の国名を設定します。国名は本文の後の角括弧で指定します。たとえば `\postcardfrom{Koji Tadokoro}[CANADA]` なら見出しは `To CANADA`、`\postcardfrom{Koji Tadokoro}[]` なら `To` だけです。国名を省略した場合と `\postcardfrom` を一度も指定していない場合は `To JAPAN` になります。同じ文書内で国名を変えるには、次の宛先を組む前に `\postcardfrom` を差出人情報とともにもう一度指定してください。

差出人の本文に `\\` または `\PostcardBreak{}` を入れると、その位置で改行します。画像と寸法は省略できます。たとえば `\postcardfrom[doc/logo-example.png][45,14]{Koji Tadokoro}` は画像を最大 45 × 14 mm に収めます。ロゴだけを使う場合は `\postcardfrom[doc/logo-example.png]{}`、本文もロゴも省く場合は `\postcardfrom{}` とします。宛先 1 件につき `\postcardinternational{氏}{名}{敬称}{郵便番号}{住所1}{住所2}` を 1 回呼び出します。

生成した TeX を再コンパイルするときは、差出人画像のコピー（`postcard-international-print.svg` または `postcard-international-print.png`）を同じディレクトリに置いてください。SVG の変換結果は `postcard-international-print_svg-raw.pdf` に保存されます。SVG を編集した後は `lualatex -shell-escape postcard-international-print.tex`、PNG または画像なしの場合は `lualatex postcard-international-print.tex` でコンパイルできます。

## 異なるレイアウトを同じ PDF にまとめる

必要なレイアウトパッケージをプリアンブルで読み込み、印刷したい順に各ページの命令を呼び出します。国内の縦書き・横書きは `\postcardsender` の差出人を共有し、海外用は `\postcardfrom` で個別に設定します。別のディレクトリで使う場合は、使用するレイアウトの `.sty` ファイルと `postcard-common.sty` を一緒に置いてください。国内用には `postcard-domestic.sty`、横書きと海外用には `postcard-image.sty` も必要です。

```latex
\documentclass{article}
\usepackage{postcard-vertical}
\usepackage{postcard-horizontal}
\usepackage{postcard-international}
\postcardsender{1919810}{東京都千代田区千代田1-1}{114棟514号室}{田所　浩二}
\postcardfrom[doc/logo-example.png]{%
  Koji Tadokoro\\
  Room 514, Bldg.\ 114\\
  1-1 Chiyoda, Chiyoda-ku\\
  Tokyo 191-9810}
\begin{document}
\postcardvertical{1919810}{東京都千代田区千代田1-1}{114棟514号室}{田所}{浩二}{様}
\postcardinternational{Koji}{Tadokoro}{}{191-9810}
  {Room 514, Bldg.\ 114}{1-1 Chiyoda, Chiyoda-ku, Tokyo}
\postcardhorizontal{1919810}{東京都千代田区千代田1-1}{114棟514号室}{田所}{浩二}{様}
\end{document}
```

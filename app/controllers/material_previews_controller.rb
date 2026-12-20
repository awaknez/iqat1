class MaterialPreviewsController < ApplicationController

  # 開発環境以外からのアクセスを禁止
  before_action :ensure_development_environment

  # 既存の広告付きレイアウトを使用しない
  layout false

  def show

     @material = {
      "version" => 1,
      "blocks" => [

        {
          "type" => "heading",
          "level" => 1,
          "content" => "SP-07 文章・コード連動型教材"
        },

        {
          "type" => "code_link",
          "title" => "配列の合計を求める処理",
          "code" => {
            "type" => "code",
            "language" => "pseudocode",
            "lines" => [
              "Data = [10, 20, 30, 40]",
              "Sum = 0",
              "i を 0 から 3 まで 1 ずつ増やしながら繰り返す:",
              "    Sum = Sum + Data[i]",
              "表示する(Sum)"
            ]
          },
          "items" => [
            {
              "id" => "prepare",
              "label" => "配列にデータを用意する",
              "targets" => [
                { "line" => 1 }
              ],
              "explanation" =>
                "配列Dataに、合計を求める対象となる4つの値を格納しています。"
            },
            {
              "id" => "initialize",
              "label" => "合計を記録する変数を用意する",
              "targets" => [
                { "line" => 2 }
              ],
              "explanation" =>
                "合計を記録する変数Sumを0で初期化しています。"
            },
            {
              "id" => "loop",
              "label" => "配列の要素を順番に取り出す",
              "targets" => [
                { "line" => 3 },
                {
                  "line" => 4,
                  "text" => "Data[i]"
                }
              ],
              "explanation" =>
                "変数iを0から3まで変化させることで、配列の各要素を順番に取り出します。"
            },
            {
              "id" => "calculate",
              "label" => "取り出した値を合計に加える",
              "targets" => [
                {
                  "line" => 4,
                  "text" => "Sum + Data[i]"
                }
              ],
              "explanation" =>
                "それまでの合計に、今回取り出した配列の要素を加えます。\n\n計算結果は再びSumに代入されます。"
            },
            {
              "id" => "output",
              "label" => "合計を表示する",
              "targets" => [
                { "line" => 5 }
              ],
              "explanation" =>
                "繰り返し処理が終了した後、Sumに格納されている合計100を表示します。"
            }
          ],
          "initial_item" => "prepare"
        },

        {
          "type" => "heading",
          "level" => 1,
          "content" => "情報のデジタル化"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "コンピュータでは、情報を**0と1の組合せ**で表現する。"
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "1．情報量の基本"
        },

        {
          "type" => "heading",
          "level" => 3,
          "content" => "① ビットとバイト"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "コンピュータが扱う情報量の最小単位を**ビット**という。\n\n8ビットでは2{{sup:8}}通りの情報を表現できる。\n\n2{{sup:8}} = 256"
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "2．2進数と10進数"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "1010{{sub:(2)}} = 10{{sub:(10)}}"
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "3．文字装飾の確認"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "太字：**情報セキュリティ**\n斜体：*Security*\n下線：{{underline:下線部①}}\n上付き文字：2{{sup:8}}\n下付き文字：(1010){{sub:2}}\nインラインコード：`Count = 0`"
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "4．改行と段落の確認"
        },

        {
          "type" => "text",
          "format" => "plain",
          "content" => "情報セキュリティには3つの要素がある。\n\n機密性\n完全性\n可用性\n\nこれらを情報セキュリティの3要素という。"
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "5．プログラミング表現の確認"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "変数 `Count` に初期値として0を代入する。\n\n条件式 `Data[i] < 10` を満たす場合に処理を行う。\n\n条件式 `Data[i] >= 10` の場合も考える。"
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "6．安全性の確認"
        },

        {
          "type" => "text",
          "format" => "plain",
          "content" => "以下のHTMLタグは文字列として表示される。\n\n<script>alert('test')</script>\n\n<b>太字にはならない</b>"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "**HTMLタグの確認**：<img src=x onerror=alert(1)>"
        },

        {
          "type" => "text",
          "format" => "plain",
          "content" => "plain形式では **太字** や {{underline:下線}} などの装飾記号もそのまま表示する。"
        },

        {
          "type" => "heading",
          "level" => 1,
          "content" => "プログラムコードの表示確認"
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "① 共通テスト形式の擬似言語"
        },
        {
          "type" => "text",
          "format" => "markdown",
          "content" => "次のプログラムは、配列`Score`に格納されている得点のうち、**70点以上の得点の個数**を求めるものである。"
        },
        {
          "type" => "code",
          "language" => "pseudocode",
          "caption" => "プログラム1",
          "line_numbers" => true,
          "start_line" => 1,
          "indent_style" => "scope",
          "indent_size" => 4,
          "lines" => [
            "Score = [60, 80, 50, 90, 70]",
            "Count = 0",
            "",
            "i を 0 から 4 まで 1 ずつ増やしながら繰り返す:",
            "    もし Score[i] >= 70 ならば:",
            "        Count = Count + 1",
            "",
            "表示する(Count)"
          ]
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "② 二重ループと条件分岐"
        },
        {
          "type" => "code",
          "language" => "pseudocode",
          "caption" => "プログラム2",
          "lines" => [
            "Count = 0",
            "i を 0 から 4 まで 1 ずつ増やしながら繰り返す:",
            "    j を 0 から 4 まで 1 ずつ増やしながら繰り返す:",
            "        もし i != j ならば:",
            "            Count = Count + 1",
            "        そうでなければ:",
            "            Count = Count + 0",
            "表示する(Count)"
          ]
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "③ 空行を含むプログラム"
        },
        {
          "type" => "code",
          "language" => "pseudocode",
          "caption" => "プログラム3",
          "lines" => [
            "Sum = 0",
            "i を 1 から 5 まで 1 ずつ増やしながら繰り返す:",
            "    Sum = Sum + i",
            "",
            "    表示する(Sum)",
            "",
            "表示する(\"終了\")"
          ]
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "④ 開始行番号の変更"
        },
        {
          "type" => "code",
          "language" => "pseudocode",
          "caption" => "プログラム4（抜粋）",
          "start_line" => 15,
          "lines" => [
            "もし Data[i] < 10 ならば:",
            "    Count = Count + 1",
            "表示する(Count)"
          ]
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "⑤ 行番号なし・Python"
        },
        {
          "type" => "code",
          "language" => "python",
          "line_numbers" => false,
          "indent_style" => "guide",
          "lines" => [
            "for i in range(5):",
            "    if i >= 2:",
            "        print(i)"
          ]
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "⑥ 通常のコード表示・JavaScript"
        },
        {
          "type" => "code",
          "language" => "javascript",
          "indent_style" => "none",
          "lines" => [
            "let count = 0;",
            "for (let i = 0; i < 5; i++) {",
            "    count = count + 1;",
            "}",
            "console.log(count);"
          ]
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "⑦ HTMLの安全性確認"
        },
        {
          "type" => "code",
          "language" => "html",
          "lines" => [
            "<h1>情報Ⅰ</h1>",
            "<script>alert('test')</script>",
            "<img src=x onerror=alert(1)>",
            "<b>太字にはならない</b>"
          ]
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "⑧ フォント・記号の確認"
        },
        {
          "type" => "code",
          "language" => "plain",
          "lines" => [
            "i  j  l  I  1",
            "O  o  0",
            "S  s  5",
            "Data[i]  Data[j]  Data[1]",
            ">=  <=  ==  !=",
            "+  -  *  /  %",
            "( )  [ ]  { }",
            "and  or  not"
          ]
        },
                {
          "type" => "heading",
          "level" => 1,
          "content" => "空欄表示機能の確認"
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "① 基本的な空欄サイズ"
        },

        {
          "type" => "text",
          "format" => "plain",
          "content" => "small：{{blank:A}}\n\nmedium：{{blank:B}}\n\nlarge：{{blank:C}}\n\nサイズ指定なし：{{blank:D}}",
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "small"
            },
            {
              "id" => "B",
              "label" => "イ",
              "size" => "medium"
            },
            {
              "id" => "C",
              "label" => "ウ",
              "size" => "large"
            },
            {
              "id" => "D",
              "label" => "エ"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "② 公開鍵暗号方式"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "**公開鍵暗号方式**では、暗号化と復号に異なる鍵を使用する。\n\n受信者の{{blank:A}}を用いて暗号化し、受信者の{{blank:B}}を用いて復号する。\n\n空欄ア、イに当てはまる用語を答えよ。",
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "medium"
            },
            {
              "id" => "B",
              "label" => "イ",
              "size" => "medium"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "③ 情報のデジタル化"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "8ビットで表現できる情報の種類は、2{{sup:8}} = {{blank:A}} 通りである。\n\n1010{{sub:(2)}} = {{blank:B}}{{sub:(10)}}\n\n{{underline:下線部①}}について、空欄{{blank:C}}に当てはまる用語を答えよ。",
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "small"
            },
            {
              "id" => "B",
              "label" => "イ",
              "size" => "small"
            },
            {
              "id" => "C",
              "label" => "ウ",
              "size" => "medium"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "④ 配列と条件分岐"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "次のプログラムは、配列`Score`に格納されている得点のうち、**70点以上の得点の個数**を求めるものである。"
        },

        {
          "type" => "code",
          "language" => "pseudocode",
          "caption" => "プログラム5",
          "lines" => [
            "Score = [60, 80, 50, 90, 70]",
            "Count = 0",
            "",
            "i を 0 から 4 まで 1 ずつ増やしながら繰り返す:",
            "    もし {{blank:A}} ならば:",
            "        Count = {{blank:B}}",
            "",
            "表示する(Count)"
          ],
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "large"
            },
            {
              "id" => "B",
              "label" => "イ",
              "size" => "medium"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "⑤ 二重ループと空欄"
        },

        {
          "type" => "code",
          "language" => "pseudocode",
          "caption" => "プログラム6",
          "lines" => [
            "Count = 0",
            "i を 0 から 4 まで 1 ずつ増やしながら繰り返す:",
            "    j を 0 から 4 まで 1 ずつ増やしながら繰り返す:",
            "        もし {{blank:A}} ならば:",
            "            Count = {{blank:B}}",
            "        そうでなければ:",
            "            Count = Count + 0",
            "表示する(Count)"
          ],
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "medium"
            },
            {
              "id" => "B",
              "label" => "イ",
              "size" => "large"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "⑥ 同じ空欄IDの繰り返し"
        },

        {
          "type" => "text",
          "format" => "plain",
          "content" => "最初の空欄：{{blank:A}}\n\n2回目の空欄：{{blank:A}}\n\n3回目の空欄：{{blank:A}}\n\n同じIDを指定すると、同じラベルとサイズで表示される。",
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "medium"
            }
          ]
        },

        {
          "type" => "code",
          "language" => "pseudocode",
          "caption" => "プログラム7",
          "lines" => [
            "Data = [10, 20, 30, 40, 50]",
            "i = {{blank:A}}",
            "表示する(Data[{{blank:A}}])"
          ],
          "blanks" => [
            {
              "id" => "A",
              "label" => "イ",
              "size" => "small"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "⑦ 長いプログラムと横スクロール"
        },

        {
          "type" => "code",
          "language" => "pseudocode",
          "caption" => "プログラム8",
          "lines" => [
            "Data = [10, 20, 30, 40, 50, 60, 70, 80, 90, 100]",
            "i を 0 から 9 まで 1 ずつ増やしながら繰り返す:",
            "    もし Data[i] >= {{blank:A}} and Data[i] <= {{blank:B}} ならば:",
            "        Result = Data[i] * 2 + {{blank:C}}",
            "        表示する(Result)"
          ],
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "large"
            },
            {
              "id" => "B",
              "label" => "イ",
              "size" => "large"
            },
            {
              "id" => "C",
              "label" => "ウ",
              "size" => "medium"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "⑧ 特殊文字と安全性"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "**HTMLエスケープの確認**\n\n<script>alert('test')</script>\n\n空欄：{{blank:A}}\n\n<img src=x onerror=alert(1)>",
          "blanks" => [
            {
              "id" => "A",
              "label" => "<b>ア</b>",
              "size" => "medium"
            }
          ]
        },

        {
          "type" => "code",
          "language" => "plain",
          "caption" => "特殊文字の確認",
          "lines" => [
            "Data[i] < {{blank:A}}",
            "Data[i] >= {{blank:A}}",
            "Result = 2 * {{blank:B}} * 3",
            "<script>alert('test')</script>"
          ],
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "small"
            },
            {
              "id" => "B",
              "label" => "<イ>",
              "size" => "medium"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 2,
          "content" => "⑨ 共通テスト風の複合問題"
        },

        {
          "type" => "heading",
          "level" => 3,
          "content" => "商品の売上金額の集計"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "ある店舗では、商品の単価を配列`Price`に、販売個数を配列`Quantity`に格納している。\n\n商品の売上金額は、**単価と販売個数の積**によって求められる。\n\nすべての商品の売上金額の合計を求めるため、次のプログラムを作成した。"
        },

        {
          "type" => "code",
          "language" => "pseudocode",
          "caption" => "プログラム9",
          "lines" => [
            "Price = [100, 150, 200, 250, 300]",
            "Quantity = [5, 3, 8, 2, 4]",
            "Total = 0",
            "",
            "i を 0 から {{blank:A}} まで 1 ずつ増やしながら繰り返す:",
            "    Sales = {{blank:B}}",
            "    Total = {{blank:C}}",
            "",
            "表示する(Total)"
          ],
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "small"
            },
            {
              "id" => "B",
              "label" => "イ",
              "size" => "large"
            },
            {
              "id" => "C",
              "label" => "ウ",
              "size" => "large"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 3,
          "content" => "問1"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "すべての商品の売上金額を集計するために、空欄{{blank:A}}に当てはまる数値を答えよ。",
          "blanks" => [
            {
              "id" => "A",
              "label" => "ア",
              "size" => "small"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 3,
          "content" => "問2"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "各商品の売上金額を求めるために、空欄{{blank:B}}に当てはまる式を答えよ。",
          "blanks" => [
            {
              "id" => "B",
              "label" => "イ",
              "size" => "small"
            }
          ]
        },

        {
          "type" => "heading",
          "level" => 3,
          "content" => "問3"
        },

        {
          "type" => "text",
          "format" => "markdown",
          "content" => "売上金額を変数`Total`に累積していくために、空欄{{blank:C}}に当てはまる式を答えよ。",
          "blanks" => [
            {
              "id" => "C",
              "label" => "ウ",
              "size" => "small"
            }
          ]
        }
      ]
    }

        # 表表示機能のプレビュー
    @material["blocks"].concat([

      {
        "type" => "heading",
        "level" => 1,
        "content" => "表表示機能の確認"
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "① 標準表"
      },

      {
        "type" => "table",
        "style" => "standard",
        "caption" => "表1 商品の販売実績",
        "headers" => [
          "商品名",
          "単価（円）",
          "販売数"
        ],
        "rows" => [
          ["ノート", 120, 35],
          ["鉛筆", 80, 42],
          ["消しゴム", 100, 28]
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "② 一次元配列"
      },

      {
        "type" => "text",
        "format" => "markdown",
        "content" => "配列`Data`に次の値が格納されている。"
      },

      {
        "type" => "table",
        "style" => "array",
        "caption" => "配列 Data",
        "rows" => [
          [10, 20, 30, 40, 50]
        ],
        "highlights" => [
          {
            "row" => 0,
            "column" => 2,
            "variant" => "focus"
          }
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "③ 二次元配列"
      },

      {
        "type" => "table",
        "style" => "array",
        "caption" => "二次元配列 Data",
        "rows" => [
          [10, 20, 30, 40],
          [50, 60, 70, 80],
          [90, 100, 110, 120]
        ],
        "highlights" => [
          {
            "row" => 1,
            "column" => 2,
            "variant" => "focus"
          }
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "④ トレース表"
      },

      {
        "type" => "table",
        "style" => "trace",
        "caption" => "表2 変数の値の変化",
        "headers" => [
          "i",
          "Data[i]",
          "Sum"
        ],
        "rows" => [
          [0, 10, 10],
          [1, 20, 30],
          [2, 30, 60],
          [3, 40, {"blank" => "A"}]
        ],
        "blanks" => [
          {
            "id" => "A",
            "label" => "ア",
            "size" => "small"
          }
        ],
        "highlights" => [
          {
            "row" => 2,
            "variant" => "focus"
          }
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "⑤ 組み合わせ選択肢"
      },

      {
        "type" => "table",
        "style" => "combination",
        "headers" => [
          "選択肢",
          "ア",
          "イ"
        ],
        "rows" => [
          ["⓪", "公開鍵", "公開鍵"],
          ["①", "公開鍵", "秘密鍵"],
          ["②", "秘密鍵", "公開鍵"],
          ["③", "秘密鍵", "秘密鍵"]
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "⑥ 関係データベース"
      },

      {
        "type" => "table",
        "style" => "relational",
        "format" => "markdown",
        "caption" => "商品表",
        "headers" => [
          "{{underline:商品ID}}",
          "商品名",
          "単価"
        ],
        "rows" => [
          ["001", "ノート", 120],
          ["002", "鉛筆", 80],
          ["003", "消しゴム", 100]
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "⑦ 文字装飾・改行・空欄"
      },

      {
        "type" => "table",
        "format" => "markdown",
        "headers" => [
          "機能",
          "表示例"
        ],
        "rows" => [
          ["太字", "**公開鍵暗号方式**"],
          ["斜体", "*Security*"],
          ["下線", "{{underline:商品ID}}"],
          ["上付き文字", "2{{sup:8}} = 256"],
          ["下付き文字", "1010{{sub:(2)}}"],
          ["コード", "`Data[i]`"],
          ["改行", "機密性\n完全性\n可用性"],
          ["セル全体の空欄", {"blank" => "A"}],
          ["文字列内の空欄", "合計{{blank:B}}円"],
          ["複数の空欄", "{{blank:A}} + {{blank:B}}"],
          ["先頭の0", "00101010"],
          ["空文字列", ""],
          ["null", nil]
        ],
        "blanks" => [
          {
            "id" => "A",
            "label" => "ア",
            "size" => "small"
          },
          {
            "id" => "B",
            "label" => "イ",
            "size" => "medium"
          }
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "⑧ 文字揃え"
      },

      {
        "type" => "table",
        "headers" => [
          "左揃え",
          "中央揃え",
          "右揃え"
        ],
        "rows" => [
          [120, 120, 120],
          ["Data", "Data", "Data"]
        ],
        "alignments" => [
          "left",
          "center",
          "right"
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "⑨ 強調表示"
      },

      {
        "type" => "table",
        "headers" => [
          "focus",
          "correct",
          "incorrect",
          "reference"
        ],
        "rows" => [
          ["注目", "正しい値", "誤った値", "参照"]
        ],
        "highlights" => [
          {
            "row" => 0,
            "column" => 0,
            "variant" => "focus"
          },
          {
            "row" => 0,
            "column" => 1,
            "variant" => "correct"
          },
          {
            "row" => 0,
            "column" => 2,
            "variant" => "incorrect"
          },
          {
            "row" => 0,
            "column" => 3,
            "variant" => "reference"
          }
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "⑩ 強調表示の優先順位"
      },

      {
        "type" => "table",
        "style" => "trace",
        "headers" => [
          "A",
          "B",
          "C",
          "D"
        ],
        "rows" => [
          [10, 20, 30, 40],
          [50, 60, 70, 80],
          [90, 100, 110, 120]
        ],
        "highlights" => [
          {
            "column" => 1,
            "variant" => "reference"
          },
          {
            "row" => 1,
            "variant" => "focus"
          },
          {
            "row" => 1,
            "column" => 1,
            "variant" => "correct"
          }
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "⑪ 横スクロール"
      },

      {
        "type" => "table",
        "style" => "array",
        "rows" => [
          [
            100, 200, 300, 400, 500,
            600, 700, 800, 900, 1000,
            1100, 1200, 1300, 1400, 1500
          ]
        ]
      },

      {
        "type" => "heading",
        "level" => 2,
        "content" => "⑫ HTMLの安全性"
      },

      {
        "type" => "table",
        "format" => "markdown",
        "caption" => "<b>表のタイトル</b>",
        "headers" => [
          "種類",
          "表示内容"
        ],
        "rows" => [
          ["HTML", "<script>alert(1)</script>"],
          ["HTMLと装飾", "**<b>Test</b>**"],
          ["比較演算子", "`Data[i] < 10`"],
          ["空欄", {"blank" => "A"}]
        ],
        "blanks" => [
          {
            "id" => "A",
            "label" => "<b>ア</b>",
            "size" => "medium"
          }
        ]
      }

    ])

    # ==================================================
    # SECTION表示確認用データ
    # SP-06-C
    # ==================================================

    @material["blocks"].concat([

      {
        "type" => "heading",
        "level" => 1,
        "content" => "SECTION表示テスト"
      },

      {
        "type" => "section",
        "title" => "SECTION1｜正解・重要ポイント",
        "collapsible" => false,
        "blocks" => [

          {
            "type" => "text",
            "format" => "markdown",
            "content" => "**正解：Sum = Sum + Data[i]**"
          },

          {
            "type" => "text",
            "content" => "配列の要素を順番に加えることで、合計値を求めることができます。"
          },

          {
            "type" => "code",
            "language" => "pseudocode",
            "caption" => "完成したプログラム",
            "lines" => [
              "Data = [10, 20, 30]",
              "Sum = 0",
              "i を 0 から 2 まで 1 ずつ増やしながら繰り返す:",
              "    Sum = Sum + Data[i]",
              "表示する(Sum)"
            ]
          }

        ]
      },

      {
        "type" => "section",
        "title" => "SECTION2｜4原則に基づく解説",
        "collapsible" => true,
        "initially_open" => false,
        "blocks" => [

          {
            "type" => "section",
            "title" => "原則①：何を解決したいのかをつかむ",
            "collapsible" => true,
            "initially_open" => true,
            "blocks" => [

              {
                "type" => "text",
                "content" => "配列に格納された値の合計を求めることが目的です。"
              },

              {
                "type" => "table",
                "style" => "array",
                "rows" => [
                  [10, 20, 30]
                ]
              }

            ]
          },

          {
            "type" => "section",
            "title" => "原則②：「やろうとしていること」をコードから見つけよう",
            "collapsible" => true,
            "initially_open" => false,
            "blocks" => [

              {
                "type" => "text",
                "content" => "問題文を手掛かりに、処理を具体的に考えます。"
              },

              {
                "type" => "code",
                "language" => "pseudocode",
                "lines" => [
                  "Sum = Sum + Data[i]"
                ]
              },

              {
                "type" => "text",
                "content" => "それまでの合計値に、現在の配列の要素を加えています。"
              }

            ]
          },

          {
            "type" => "section",
            "title" => "原則③：図やトレース表を書こう",
            "collapsible" => true,
            "initially_open" => false,
            "blocks" => [

              {
                "type" => "table",
                "style" => "trace",
                "caption" => "変数Sumの変化",
                "headers" => [
                  "i",
                  "Data[i]",
                  "処理前のSum",
                  "処理後のSum"
                ],
                "rows" => [
                  [0, 10, 0, 10],
                  [1, 20, 10, 30],
                  [2, 30, 30, 60]
                ],
                "highlights" => [
                  {
                    "row" => 2,
                    "column" => 3,
                    "variant" => "correct"
                  }
                ]
              },

              {
                "type" => "text",
                "format" => "markdown",
                "content" => "最終的にSumの値は**60**になります。"
              }

            ]
          },

          {
            "type" => "section",
            "title" => "原則④：「具体例」を「一般的な処理」に置き換える",
            "collapsible" => true,
            "initially_open" => false,
            "blocks" => [

              {
                "type" => "text",
                "content" => "配列の要素数が変化しても、同じ考え方を利用できます。"
              }

            ]
          }

        ]
      },

      {
        "type" => "section",
        "title" => "SECTION3｜選択肢ごとの解説",
        "collapsible" => true,
        "initially_open" => false,
        "blocks" => [

          {
            "type" => "heading",
            "level" => 2,
            "content" => "正しい処理"
          },

          {
            "type" => "code",
            "language" => "pseudocode",
            "line_numbers" => false,
            "lines" => [
              "Sum = Sum + Data[i]"
            ]
          },

          {
            "type" => "text",
            "content" => "それまでの合計値を保持しながら、配列の要素を加えています。"
          },

          {
            "type" => "heading",
            "level" => 2,
            "content" => "誤った処理"
          },

          {
            "type" => "code",
            "language" => "pseudocode",
            "line_numbers" => false,
            "lines" => [
              "Sum = Data[i]"
            ]
          },

          {
            "type" => "text",
            "content" => "それまでの合計値が上書きされてしまいます。"
          }

        ]
      },

      {
        "type" => "section",
        "title" => "SECTION4｜この問題から学べること",
        "collapsible" => true,
        "initially_open" => false,
        "blocks" => [

          {
            "type" => "text",
            "format" => "markdown",
            "content" => "**合計値を求める処理の基本パターン**"
          },

          {
            "type" => "code",
            "language" => "pseudocode",
            "line_numbers" => false,
            "lines" => [
              "合計 = 0",
              "配列の各要素について繰り返す:",
              "    合計 = 合計 + 配列の要素"
            ]
          },

          {
            "type" => "text",
            "content" => "売上の集計や得点の合計など、さまざまな処理に応用できます。"
          }

        ]
      }

    ])

    @material["blocks"] << {
      "type" => "heading",
      "level" => 2,
      "content" => "SP-07-D 部分ハイライト確認"
    }

    @material["blocks"] << {
      "type" => "code_link",
      "title" => "配列の合計を求める処理",
      "code" => {
        "type" => "code",
        "language" => "pseudocode",
        "lines" => [
          "Data = [10, 20, 30, 40]",
          "Sum = 0",
          "i を 0 から 3 まで 1 ずつ増やしながら繰り返す:",
          "    Sum = Sum + Data[i]",
          "表示する(Sum)"
        ]
      },
      "items" => [
        {
          "id" => "prepare",
          "label" => "配列と変数を用意する",
          "targets" => [
            { "line" => 1 },
            { "line" => 2 }
          ],
          "explanation" => "配列Dataを用意し、合計を記録する変数Sumを0にする。"
        },
        {
          "id" => "loop",
          "label" => "配列の要素を順番に取り出す",
          "targets" => [
            { "line" => 3 },
            {
              "line" => 4,
              "text" => "Data[i]"
            }
          ],
          "explanation" => "iを変化させ、Data[i]で配列の要素を順番に取り出す。"
        },
        {
          "id" => "calculate",
          "label" => "取り出した値を合計に加える",
          "targets" => [
            {
              "line" => 4,
              "text" => "Sum + Data[i]"
            }
          ],
          "explanation" => "それまでの合計に、今回取り出した値を加える。"
        },
        {
          "id" => "assign",
          "label" => "計算結果を変数に代入する",
          "targets" => [
            {
              "line" => 4,
              "text" => "Sum ="
            }
          ],
          "explanation" => "右辺の計算結果を左辺の変数Sumに代入する。"
        },
        {
          "id" => "previous_sum",
          "label" => "それまでの合計を参照する",
          "targets" => [
            {
              "line" => 4,
              "text" => "Sum",
              "occurrence" => 2
            }
          ],
          "explanation" => "右辺のSumは、計算前の合計を表している。"
        },
        {
          "id" => "compare",
          "label" => "代入先と参照元を確認する",
          "targets" => [
            {
              "line" => 4,
              "text" => "Sum",
              "occurrence" => 1
            },
            {
              "line" => 4,
              "text" => "Sum",
              "occurrence" => 2
            }
          ],
          "explanation" => "同じ変数名でも、左辺と右辺では役割が異なる。"
        },
        {
          "id" => "display",
          "label" => "合計を表示する",
          "targets" => [
            { "line" => 5 }
          ],
          "explanation" => "繰り返しが終了した後、合計を表示する。"
        }
      ],
      "initial_item" => "loop"
    }

    @material["blocks"] << {
      "type" => "code_link",
      "title" => "空欄を含むコードの部分強調",
      "code" => {
        "type" => "code",
        "language" => "pseudocode",
        "start_line" => 10,
        "lines" => [
          "もし Score[i] > Max ならば:",
          "    Max = {{blank:A}}",
          "    Count = Count + 1"
        ],
        "blanks" => [
          {
            "id" => "A",
            "label" => "ア",
            "size" => "medium"
          }
        ]
      },
      "items" => [
        {
          "id" => "condition",
          "label" => "条件式を確認する",
          "targets" => [
            {
              "line" => 10,
              "text" => "Score[i] > Max"
            }
          ],
          "explanation" => "現在の得点と最大値を比較する。"
        },
        {
          "id" => "assign",
          "label" => "空欄の代入先を確認する",
          "targets" => [
            {
              "line" => 11,
              "text" => "Max"
            }
          ],
          "explanation" => "空欄に入る式の計算結果をMaxに代入する。"
        },
        {
          "id" => "count",
          "label" => "カウントを増やす",
          "targets" => [
            {
              "line" => 12,
              "text" => "Count",
              "occurrence" => 1
            },
            {
              "line" => 12,
              "text" => "1"
            }
          ],
          "explanation" => "変数Countの値を1増やす。"
        },
        {
          "id" => "branch",
          "label" => "条件成立時の処理を確認する",
          "targets" => [
            { "line" => 11 },
            { "line" => 12 }
          ],
          "explanation" => "条件が成立した場合に実行される処理を確認する。"
        }
      ]
    }

    # ========================================
    # SP-07-G 実教材による総合テスト
    # PB07 / SIM07A
    # ========================================

    pb07_path = Rails.root.join(
      "test",
      "fixtures",
      "materials",
      "PB07_SIM07A.json"
    )

    pb07_material = JSON.parse(
      File.read(pb07_path, encoding: "UTF-8")
    )


    @material["blocks"].concat(pb07_material.fetch("blocks"))

    # SP-08 PB07 SIM07B ステップ実行型教材
    pb07_trace_path = Rails.root.join(
      "test",
      "fixtures",
      "materials",
      "PB07_SIM07B.json"
    )

    pb07_trace_material = JSON.parse(
      File.read(
        pb07_trace_path,
        encoding: "UTF-8"
      )
    )

    @material["blocks"].concat(
      pb07_trace_material.fetch("blocks")
    )

    # SP-08-C 複数教材の独立動作確認用
    @material["blocks"].concat(
      pb07_trace_material.fetch("blocks").deep_dup
    )

        # SP-09 二重ループ確認用教材

    sp09_path = Rails.root.join(
      "test",
      "fixtures",
      "materials",
      "SP09_DOUBLE_LOOP_DEMO.json"
    )

    sp09_material = JSON.parse(
      File.read(
        sp09_path,
        encoding: "UTF-8"
      )
    )

    @material["blocks"].concat(
      sp09_material.fetch("blocks")
    )

  end

  private

  def ensure_development_environment

    head :not_found unless Rails.env.development?

  end

end

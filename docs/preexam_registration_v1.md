# P-3-07｜教材登録仕様 v1・導入手順
2026-12-23

対象：i-qat / Rails 6.1.7.10、PostgreSQL、P-3-04採点サービス、SP-09教材表示エンジン。
新規ファイルのみ。既存ソース・マイグレーション・シードは変更しない。

## 1. 登録用JSON仕様

UTF-8（BOM付きも読込可）、1ファイルにつき1教材のJSONオブジェクトを用意する。複数ファイルはまとめて指定できる。トップレベルおよび登録用オブジェクトでは未定義項目を拒否する。
表示用の各content_blocks、commentary_blocksは既存Materials::Validatorの仕様に準拠。登録側で新しいブロックタイプは追加しない。

| 項目 | 必須 | 内容 |
| --- | --- | --- |
| version | ○ | 整数1（登録形式のバージョン） |
| material_series | ○ | preexam_2027_basic または preexam_2027_practice |
| material_code | ○ | basicはPB01～PB30、practiceはPP01～PP05 |
| material_title | ○ | 空でない文字列、200文字以内 |
| material_difficulty | ○ | 整数1～5 |
| question | ○ | 問題文データ（下記） |
| response_spec | ○ | Graderの回答仕様 |
| choices | ○ | 選択肢レコードの配列 |
| answer | ○ | 1教材につき1正解レコード |

### question
- content_blocks：必須。既存の {"version":1,"blocks":[...]} の表示用JSON。最低1つの空欄が必要。
- text：任意の補助文字列。省略時はmaterial_titleがDBのtextに入る。
- hint：任意のヒント文字列。

### response_spec
- version：整数1。
- blanks：1個以上の配列。各要素は id, label, answer_group_key を持つ。
- id：英字で始まる32文字以内の英数字。教材内で一意。
- label：20文字以内の空欄表示名（改行・タブ不可）。異なる空欄間で重複不可。
- answer_group_key：空でない64文字以内の文字列。
- 問題文に定義した空欄ID・labelと完全一致すること。別ブロックに同じ空欄が再登場する場合は同一ID・同一label。
- 並び順は空欄の回答順。複数空欄が同じ解答群を参照してよい。

例：
```json
{"version":1,"blanks":[
  {"id":"A","label":"ア","answer_group_key":"G01"},
  {"id":"B","label":"イ","answer_group_key":"G01"},
  {"id":"C","label":"ウ","answer_group_key":"G02"}
]}
```

### choices
各要素は次の通り。
- answer_group_key（必須）：response_specで参照されている解答群。
- option_key（必須）：0以上の整数を表す数字の文字列（例 "0", "1", "10"）。先頭の余分なゼロは不可、9桁以内。
- choice / content_blocks：選択肢本文。少なくとも一方必須。ブロックを指定した場合は既存Validatorで検証。
- commentary / commentary_blocks：選択肢別解説。少なくとも一方必須。ブロックを指定した場合は既存Validatorで検証。
- 解答群ごとに最低2つの異なる番号が必要。選択肢は必ず回答仕様が参照する群に所属する。
- 番号は群内で一意、異なる群では再利用可能。
- is_answerは入力不可。新方式では空欄別のcorrect_responsesが正解の唯一の基準となる。

### answer
- answer：任意の補助文字列。
- correct_responses：必須。すべての空欄IDをキーとし、対応する解答群のoption_keyを値とするオブジェクト。例 {"A":"0","B":"1","C":"1"}。
- content_blocks：必須。既存ExplanationDocumentの4原則形式。version=1、explanation_layout="four_principles"。
- SECTION1｜正解・重要ポイント（折りたたみなし）、SECTION2｜4原則に基づく解説（折りたたみ・初期閉）、SECTION4｜この問題から学べること（折りたたみ・初期閉）の順。
- SECTION2に既存の正式タイトル・順序で原則①～④のsectionを配置する。選択肢解説（SECTION3相当）はchoices側に収録する。

完全な構造例：test/fixtures/materials/registration/sample.json。仮の練習問題であり、承認済PB01ではない。CLIではこのサンプルの実登録を拒否する（テストではテストDB上でImporterを直接使用）。

### DB対応
| 登録用データ | DB |
| --- | --- |
| material_* / response_spec | questionsの同名カラム |
| question.text / hint / content_blocks | questionsの同名カラム |
| genre_id / level_id | 実行時に指定する既存マスタID |
| choices配列 | choicesに各1件。question_idを自動設定 |
| answer | answersに1件。question_idを自動設定 |

ID、created_at、updated_at、published_at、priority_id等は入力不可。この段階では公開日時は常にnil、選択肢のis_answerはfalse。従来教材用の採点には混入しない。
難易度は教材原稿の1～5を採用。ジャンルとレベルは本番と開発のIDが同じとは限らないため、マスタは作成せずバッチ単位で既存IDを指定する。

## 2. 登録機能
- RegistrationValidator.new(document).valid? はDB非依存、errorsは {path:, message:} の配列。
- RegistrationImporter.new(documents, genre_id: ..., level_id: ...).call(dry_run: true)。
- dry-runは参照・検証のみでINSERT/UPDATE/DELETEを行わない。登録予定件数・コードを表示する。
- 実登録は全件を同一トランザクションにまとめ、登録前に全件検証。保存後に各教材のPreexam::Grader#validate_material!を実行。途中エラーなら全件ロールバック（PostgreSQLの採番に欠番が生じる可能性はある）。
- 重複は入力バッチおよびDBの(material_series, material_code)で検出する。解答群+選択肢番号の重複も拒否。既存の一意インデックスでも競合を防ぐ。更新・削除・上書きはしない。
- 公開処理無し。採点は既存Graderの完答判定と空欄別正答率を使用。
- CLIはRails developmentかつローカルPostgreSQLのiqat1_developmentのみ。別DBは拒否する。実登録は明示的な--applyが必要。
- 複数ファイルを指定した場合も、その1回の呼び出しが登録単位。ディレクトリ指定は直下の*.jsonのみ（再帰なし）。エラー時は終了コード1。

## 3. Windows PowerShell 導入・テスト
VSCode、iqat1リポジトリ直下、ブランチfeature/material-rendererで実行する。既存サーバーが動いていればCtrl+Cで停止する。ZIPファイル名を確認してから実行する。

```powershell
cd "$HOME\Documents\GitHub\iqat1"
git branch --show-current
git status --short
```

ZIPをダウンロードフォルダに保存して、下記を一括実行。既存ファイルがある場合はコピーを開始せず停止する。

```powershell
& {
  $ErrorActionPreference = 'Stop'
  if (-not (Test-Path app/models/question.rb) -or ((git branch --show-current) -ne 'feature/material-renderer')) {
    throw 'Check repository and branch.'
  }
  $zip = Join-Path $HOME 'Downloads\iqat_P-3-07.zip'
  $src = Join-Path $env:TEMP ('iqat-p307-' + [guid]::NewGuid().ToString('N'))
  Expand-Archive -LiteralPath $zip -DestinationPath $src
  $files = @(
    'app/services/materials/registration_validator.rb',
    'app/services/materials/registration_importer.rb',
    'script/import_preexam_materials.rb',
    'test/services/materials/registration_validator_test.rb',
    'test/services/materials/registration_importer_test.rb',
    'test/fixtures/materials/registration/sample.json',
    'docs/preexam_registration_v1.md'
  )
  foreach ($file in $files) {
    if (Test-Path $file) { throw "Already exists: $file" }
    if (-not (Test-Path (Join-Path $src $file))) { throw "Missing in ZIP: $file" }
  }
  foreach ($file in $files) {
    New-Item -ItemType Directory -Force -Path (Split-Path $file) | Out-Null
    Copy-Item -LiteralPath (Join-Path $src $file) -Destination $file
  }
  Write-Host 'P-3-07 files installed.'
}
```

DB接続パスワードを同じPowerShellの環境変数へ設定する。パスワードをチャットに貼らない。

```powershell
$secret = Read-Host "PostgreSQL password" -AsSecureString
$env:IQAT_LOCAL_DB_PASSWORD = [System.Net.NetworkCredential]::new('', $secret).Password
Remove-Variable secret
$env:PARALLEL_WORKERS = '1'
$env:NODE_OPTIONS = '--openssl-legacy-provider'
```

新規ファイルのRuby構文検査とテスト：

```powershell
ruby -c app/services/materials/registration_validator.rb
ruby -c app/services/materials/registration_importer.rb
ruby -c script/import_preexam_materials.rb
ruby -c test/services/materials/registration_validator_test.rb
ruby -c test/services/materials/registration_importer_test.rb
bundle exec rails runner -e test 'puts ActiveRecord::Base.connection.current_database'
bundle exec rails test test/services/materials/registration_validator_test.rb test/services/materials/registration_importer_test.rb
```

期待結果：5件Syntax OK、test DB名iqat1_test、26 runs・0 failures・0 errors・0 skips（実環境で要確認）。テストDB名が異なる場合は実行しない。

開発DBドライラン前の確認：

```powershell
bundle exec rails runner -e development 'p Genre.pluck(:id,:name); p Level.pluck(:id,:name); p [Question.count,Choice.count,Answer.count]'
```

過去確認の開発マスタID=1,1を使用する例。IDが存在することを確認してから実行。

```powershell
bundle exec rails runner -e development script/import_preexam_materials.rb -- --genre-id 1 --level-id 1 --dry-run test/fixtures/materials/registration/sample.json
$LASTEXITCODE
bundle exec rails runner -e development 'p [Question.count,Choice.count,Answer.count]; p Question.preexam_materials.count'
git status --short
```

期待結果：DRY RUN OK (no writes)、material_count=1、choice_count=5、answer_count=1、question_ids=[]、終了コード0。件数は実行前後同一。今回のP-3-07では実教材の--applyを行わない。

後続工程で承認済JSONを登録する場合の構文（今回は実行しない）：
```powershell
bundle exec rails runner -e development script/import_preexam_materials.rb -- --genre-id 1 --level-id 1 --apply path/to/approved_material.json
```

提出物：テスト末尾、ドライラン出力と終了コード、実行前後の件数、git status --short。確認後にコミットする。push・本番操作は実施しない。

## 4. 検証状況・判断事項
提出用261223-2.zipの実際のschema.rb、モデル、Materialsの表示Validator／ExplanationDocument等、Grader、既存スクリプト・テスト・JSONを照合した。新規ファイルの内容とサンプルのJSON構文・相互参照を静的に確認した。
作業環境にRuby/Rails/PostgreSQLがなく、Ruby構文検査、Railsテスト、DB実登録、既存機能の回帰テストは未実行。成功を保証するものではない。試験登録は次工程で別途確認する。
登録用のタイトル、解答群、選択肢番号に長さ制限を設け、選択肢別解説を必須、異なる空欄のラベルを一意、各群2件以上とした。これらは今回の登録データ品質維持のための入力規約であり、既存の表示・採点サービス自体は変更していない。

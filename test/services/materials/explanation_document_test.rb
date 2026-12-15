require "minitest/autorun"

require_relative "../../../app/services/materials/explanation_document"

class ExplanationDocumentTest < Minitest::Test

  Document = Materials::ExplanationDocument

  def text_block(content = "テスト用の解説文です。")

    {
      "type" => "text",
      "content" => content
    }

  end

  def section_block(title, children, collapsible: true)

    {
      "type" => "section",
      "title" => title,
      "collapsible" => collapsible,
      "initially_open" => false,
      "blocks" => children
    }

  end

  def valid_document

    principles = Document::PRINCIPLE_TITLES.values.map do |title|

      section_block(
        title,
        [text_block]
      )

    end

    {
      "version" => 1,
      "explanation_layout" => "four_principles",
      "blocks" => [

        section_block(
          Document::SECTION_TITLES["section1"],
          [text_block("正解・重要ポイントです。")],
          collapsible: false
        ),

        section_block(
          Document::SECTION_TITLES["section2"],
          principles
        ),

        section_block(
          Document::SECTION_TITLES["section4"],
          [text_block("一般化・応用の解説です。")]
        )

      ]
    }

  end

  # 01 従来方式
  def test_legacy_document

    document = Document.new(nil)

    assert document.legacy?
    assert document.valid?
    refute document.structured?

  end

  # 02 通常の教材ブロック方式
  def test_standard_document

    document = Document.new(
      {
        "version" => 1,
        "blocks" => [text_block]
      }
    )

    assert document.standard?
    assert document.valid?
    refute document.structured?

  end

  # 03 正常な4原則方式
  def test_structured_document

    document = Document.new(valid_document)

    assert document.structured?
    assert document.valid?
    assert_empty document.errors

  end

  # 04 Hash以外のデータを拒否する
  def test_invalid_document_type

    document = Document.new("解説文")

    refute document.valid?

  end

  # 05 未対応の解説形式を拒否する
  def test_unknown_layout

    data = valid_document
    data["explanation_layout"] = "unknown"

    document = Document.new(data)

    refute document.valid?

  end

  # 06 nullの解説形式を拒否する
  def test_null_layout

    data = valid_document
    data["explanation_layout"] = nil

    document = Document.new(data)

    refute document.valid?

  end

  # 07 未対応バージョンを拒否する
  def test_invalid_version

    data = valid_document
    data["version"] = 999

    document = Document.new(data)

    refute document.valid?

  end

  # 08 SECTION不足
  def test_missing_section

    data = valid_document
    data["blocks"].pop

    document = Document.new(data)

    refute document.valid?

  end

  # 09 SECTION3の重複登録を拒否する
  def test_extra_section3

    data = valid_document

    data["blocks"].insert(
      2,
      section_block(
        Document::SECTION_TITLES["section3"],
        [text_block]
      )
    )

    document = Document.new(data)

    refute document.valid?

  end

  # 10 SECTIONの順番
  def test_wrong_section_order

    data = valid_document

    data["blocks"][0], data["blocks"][1] =
      data["blocks"][1], data["blocks"][0]

    document = Document.new(data)

    refute document.valid?

  end

  # 11 SECTION1は常時表示
  def test_section1_must_be_static

    data = valid_document
    data["blocks"][0]["collapsible"] = true

    document = Document.new(data)

    refute document.valid?

  end

  # 12 SECTION2は折りたたみ可能
  def test_section2_must_be_collapsible

    data = valid_document
    data["blocks"][1]["collapsible"] = false

    document = Document.new(data)

    refute document.valid?

  end

  # 13 SECTION2は初期状態で閉じる
  def test_section2_must_be_initially_closed

    data = valid_document
    data["blocks"][1]["initially_open"] = true

    document = Document.new(data)

    refute document.valid?

  end

  # 14 SECTION4は折りたたみ可能
  def test_section4_must_be_collapsible

    data = valid_document
    data["blocks"][2]["collapsible"] = false

    document = Document.new(data)

    refute document.valid?

  end

  # 15 SECTION4は初期状態で閉じる
  def test_section4_must_be_initially_closed

    data = valid_document
    data["blocks"][2]["initially_open"] = true

    document = Document.new(data)

    refute document.valid?

  end

  # 16 原則不足
  def test_missing_principle

    data = valid_document
    data["blocks"][1]["blocks"].pop

    document = Document.new(data)

    refute document.valid?

  end

  # 17 原則の順番
  def test_wrong_principle_order

    data = valid_document
    principles = data["blocks"][1]["blocks"]

    principles[0], principles[1] =
      principles[1], principles[0]

    document = Document.new(data)

    refute document.valid?

  end

  # 18 原則の名称
  def test_wrong_principle_title

    data = valid_document

    data["blocks"][1]["blocks"][0]["title"] =
      "別のタイトル"

    document = Document.new(data)

    refute document.valid?

  end

  # 19 原則を常時表示する設定も許可する
  def test_static_principle

    data = valid_document

    data["blocks"][1]["blocks"][0]["collapsible"] =
      false

    document = Document.new(data)

    assert document.valid?

  end

  # 20 原則を初期状態で開く設定も許可する
  def test_initially_open_principle

    data = valid_document

    data["blocks"][1]["blocks"][0]["initially_open"] =
      true

    document = Document.new(data)

    assert document.valid?

  end

  # 21 原則内部の不正な教材を拒否する
  def test_invalid_principle_content

    data = valid_document

    data["blocks"][1]["blocks"][0]["blocks"] = [
      {
        "type" => "unknown"
      }
    ]

    document = Document.new(data)

    refute document.valid?

  end

  # 22 SECTION1を取り出す
  def test_extract_section1

    document = Document.new(valid_document)
    section = document.section_document("section1")

    assert_equal 1, section["version"]

    assert_equal(
      Document::SECTION_TITLES["section1"],
      section["blocks"][0]["title"]
    )

  end

  # 23 SECTION2を取り出す
  def test_extract_section2

    document = Document.new(valid_document)
    section = document.section_document("section2")

    assert_equal(
      4,
      section["blocks"][0]["blocks"].length
    )

  end

  # 24 SECTION4を取り出す
  def test_extract_section4

    document = Document.new(valid_document)
    section = document.section_document("section4")

    assert_equal(
      Document::SECTION_TITLES["section4"],
      section["blocks"][0]["title"]
    )

  end

  # 25 SECTION3はanswersから取り出さない
  def test_section3_is_not_stored_in_answer

    document = Document.new(valid_document)

    assert_nil document.section_document("section3")

  end

  # 26 不正な解説データからは取り出さない
  def test_extract_from_invalid_document

    data = valid_document
    data["blocks"].pop

    document = Document.new(data)

    assert_nil document.section_document("section1")

  end

  # 27 通常形式からはSECTIONを取り出さない
  def test_extract_from_standard_document

    document = Document.new(
      {
        "version" => 1,
        "blocks" => [text_block]
      }
    )

    assert_nil document.section_document("section1")

  end

  # 28 再検証時にエラーを初期化する
  def test_errors_are_reset

    data = valid_document
    data["explanation_layout"] = "unknown"

    document = Document.new(data)

    refute document.valid?

    data["explanation_layout"] = "four_principles"

    assert document.valid?
    assert_empty document.errors

  end

  # 29 エラー位置を確認する
  def test_error_path

    data = valid_document
    data["blocks"][0]["title"] = "不正なタイトル"

    document = Document.new(data)

    refute document.valid?

    assert_equal(
      "blocks[0].title",
      document.errors.first[:path]
    )

  end

  # 30 取り出したSECTIONも既存Validatorで検証できる
  def test_extracted_sections_are_valid_materials

    document = Document.new(valid_document)

    %w[section1 section2 section4].each do |section_id|

      material = document.section_document(section_id)

      assert Materials::Validator.new(material).valid?

    end

  end

end
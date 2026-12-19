require "minitest/autorun"
require "json"

require_relative "../../../app/services/materials/step_trace_formatter"
require_relative "../../../app/services/materials/table_formatter"
require_relative "../../../app/services/materials/table_validator"

class StepTraceTableTest < Minitest::Test

  def base_block
    path = File.expand_path(
      "../../fixtures/materials/PB07_SIM07B.json",
      __dir__
    )

    document = JSON.parse(
      File.read(path, encoding: "UTF-8")
    )

    document.fetch("blocks").find do |block|
      block["type"] == "step_trace"
    end
  end

  def trace_table(block = base_block)
    Materials::StepTraceFormatter.new(block)
      .format
      .fetch(:trace_table)
  end

  # 01. 基本設定
  def test_table_settings
    table = trace_table

    assert_equal "table", table["type"]
    assert_equal "trace", table["style"]
    assert_equal "plain", table["format"]
    assert_equal "トレース表", table["caption"]
  end

  # 02. 見出しの自動生成
  def test_headers
    assert_equal(
      ["STEP", "実行行", "num1", "num2", "x"],
      trace_table["headers"]
    )
  end

  # 03. 全ステップの値
  def test_rows
    assert_equal(
      [
        [0, "—", "17", "32", "0"],
        [1, "08", "17", "32", "17"],
        [2, "09", "32", "32", "17"],
        [3, "10", "32", "17", "17"]
      ],
      trace_table["rows"]
    )
  end

  # 04. 代入先の強調
  def test_write_highlights
    assert_equal(
      [
        {"row" => 1, "column" => 4, "variant" => "focus"},
        {"row" => 2, "column" => 2, "variant" => "focus"},
        {"row" => 3, "column" => 3, "variant" => "focus"}
      ],
      trace_table["highlights"]
    )
  end

  # 05. 値が変化しなくても代入先は強調する
  def test_write_without_value_change
    block = base_block

    block["steps"][1]["values"]["x"] = 0

    table = trace_table(block)

    assert_equal "0", table["rows"][1][4]

    assert_includes(
      table["highlights"],
      {"row" => 1, "column" => 4, "variant" => "focus"}
    )
  end

  # 06. 未代入・真偽値の表示
  def test_special_values
    block = base_block

    block["steps"][0]["values"] = {
      "num1" => nil,
      "num2" => true,
      "x" => false
    }

    assert_equal(
      [0, "—", "—", "true", "false"],
      trace_table(block)["rows"][0]
    )
  end

  # 07. 文字列・空文字列・小数
  def test_string_and_float_values
    block = base_block

    block["steps"][0]["values"] = {
      "num1" => "001",
      "num2" => "",
      "x" => 3.14
    }

    assert_equal(
      [0, "—", '"001"', '""', "3.14"],
      trace_table(block)["rows"][0]
    )
  end

  # 08. 複数行と重複する行番号
  def test_multiple_target_lines
    block = base_block

    block["steps"][1]["targets"] = [
      {"line" => 8},
      {"line" => 8, "text" => "num1"},
      {"line" => 9}
    ]

    assert_equal(
      "08, 09",
      trace_table(block)["rows"][1][1]
    )
  end

  # 09. トレース表を非表示にする
  def test_hidden_trace_table
    block = base_block
    block["display"]["trace_table"] = false

    assert_nil trace_table(block)
  end

  # 10. 表示設定を省略した場合
  def test_default_visibility
    block = base_block
    block.delete("display")

    refute_nil trace_table(block)
  end

  # 11. 変数ボックスを非表示にしても生成する
  def test_table_without_variable_boxes
    block = base_block
    block["display"]["variables"] = false
    block["display"]["arrows"] = false

    result = Materials::StepTraceFormatter.new(block).format

    assert_equal false, result[:show_variables]
    refute_nil result[:trace_table]
  end

  # 12. 既存のTableValidatorとの互換性
  def test_table_validator_compatibility
    validator = Materials::TableValidator.new(
      trace_table,
      "trace_table"
    )

    assert validator.valid?, validator.errors.inspect
  end

  # 13. 既存のTableFormatterとの互換性
  def test_table_formatter_compatibility
    result = Materials::TableFormatter.new(
      trace_table
    ).format

    assert_equal "trace", result[:style]
    assert_equal 4, result[:row_count]
    assert_equal 5, result[:column_count]
    assert_equal "focus", result[:rows][1][4][:highlight]
    assert_equal "focus", result[:rows][2][2][:highlight]
    assert_equal "focus", result[:rows][3][3][:highlight]
    assert_nil result[:rows][0][2][:highlight]
  end

  # 14. 再実行と元データの保持
  def test_repeatability
    block = base_block
    original = Marshal.load(Marshal.dump(block))

    formatter = Materials::StepTraceFormatter.new(block)

    first = formatter.format
    second = formatter.format

    assert_equal first, second
    assert_equal original, block
  end

  # 15. 変数数の上限でも内部生成できる
  def test_maximum_variable_count
    block = base_block

    block["variables"] = 30.times.map do |index|
      {
        "id" => "v#{index}",
        "label" => "v#{index}"
      }
    end

    block["steps"].each do |step|
      step["values"] = 30.times.each_with_object({}) do |index, values|
        values["v#{index}"] = index
      end

      step["writes"] = []
      step["arrows"] = []
    end

    result = Materials::TableFormatter.new(
      trace_table(block)
    ).format

    assert_equal 32, result[:column_count]
    assert_equal 4, result[:row_count]
    assert_equal "29", result[:rows][0][31][:text]
  end

end
require "minitest/autorun"

require_relative "../../../app/services/materials/validator"

class StepTraceValidatorTest < Minitest::Test

  def setup
    @block = {
      "type" => "step_trace",
      "title" => "変数の値を入れ替える",
      "code" => {
        "type" => "code",
        "language" => "pseudocode",
        "start_line" => 8,
        "lines" => [
          "x = num1",
          "num1 = num2",
          "num2 = x"
        ]
      },
      "variables" => [
        { "id" => "num1", "label" => "num1" },
        { "id" => "num2", "label" => "num2" },
        { "id" => "x", "label" => "x" }
      ],
      "steps" => [
        {
          "label" => "実行前",
          "targets" => [],
          "values" => {
            "num1" => 17,
            "num2" => 32,
            "x" => nil
          },
          "explanation" => "実行前の状態です。"
        },
        {
          "label" => "一時保存",
          "targets" => [
            { "line" => 8 }
          ],
          "values" => {
            "num1" => 17,
            "num2" => 32,
            "x" => 17
          },
          "writes" => ["x"],
          "arrows" => [
            { "from" => "num1", "to" => "x" }
          ],
          "explanation" => "num1をxに保存します。"
        },
        {
          "label" => "上書き",
          "targets" => [
            { "line" => 9 }
          ],
          "values" => {
            "num1" => 32,
            "num2" => 32,
            "x" => 17
          },
          "writes" => ["num1"],
          "arrows" => [
            { "from" => "num2", "to" => "num1" }
          ],
          "explanation" => "num2をnum1に代入します。"
        },
        {
          "label" => "入れ替え完了",
          "targets" => [
            { "line" => 10 }
          ],
          "values" => {
            "num1" => 32,
            "num2" => 17,
            "x" => 17
          },
          "writes" => ["num2"],
          "arrows" => [
            { "from" => "x", "to" => "num2" }
          ],
          "explanation" => "xをnum2に代入します。"
        }
      ],
      "display" => {
        "variables" => true,
        "arrows" => true,
        "trace_table" => true
      }
    }
  end

  # 正常系

  def test_valid_step_trace
    assert_valid
  end

  def test_without_display
    @block.delete("display")
    assert_valid
  end

  def test_partial_highlight
    @block["steps"][1]["targets"] = [
      { "line" => 8, "text" => "num1" }
    ]

    assert_valid
  end

  def test_step_without_code_highlight
    @block["steps"][1]["targets"] = []
    assert_valid
  end

  def test_supported_value_types
    values = [
      nil,
      0,
      "",
      false,
      true,
      "0",
      -10,
      3.14
    ]

    values.each do |value|
      @block["steps"][0]["values"]["x"] = value
      assert_valid
    end
  end

  def test_write_without_value_change
    @block["steps"][1]["values"]["x"] = nil
    assert_valid
  end

  def test_nested_in_section
    document = {
      "version" => 1,
      "blocks" => [
        {
          "type" => "section",
          "title" => "原則③",
          "collapsible" => true,
          "blocks" => [@block]
        }
      ]
    }

    validator = Materials::Validator.new(document)

    assert validator.valid?, validator.errors.inspect
  end

  # 変数定義の異常系

  def test_duplicate_variable_id
    @block["variables"][1]["id"] = "num1"
    assert_invalid("blocks[0].variables[1].id")
  end

  def test_invalid_variable_id
    @block["variables"][0]["id"] = "1num"
    assert_invalid("blocks[0].variables[0].id")
  end

  def test_empty_variables
    @block["variables"] = []
    assert_invalid("blocks[0].variables")
  end

  # 変数値の異常系

  def test_missing_variable_value
    @block["steps"][1]["values"].delete("x")
    assert_invalid("blocks[0].steps[1].values.x")
  end

  def test_unknown_variable_value
    @block["steps"][1]["values"]["unknown"] = 10
    assert_invalid("blocks[0].steps[1].values.unknown")
  end

  def test_invalid_value_type
    @block["steps"][1]["values"]["x"] = [1, 2]
    assert_invalid("blocks[0].steps[1].values.x")
  end

  def test_infinite_float
    @block["steps"][1]["values"]["x"] = Float::INFINITY
    assert_invalid("blocks[0].steps[1].values.x")
  end

  def test_value_string_too_long
    @block["steps"][1]["values"]["x"] = "a" * 1001
    assert_invalid("blocks[0].steps[1].values.x")
  end

  # コード・ハイライトの異常系

  def test_invalid_code_line
    @block["steps"][1]["targets"] = [
      { "line" => 999 }
    ]

    assert_invalid("blocks[0].steps[1].targets[0].line")
  end

  def test_invalid_partial_highlight
    @block["steps"][1]["targets"] = [
      { "line" => 8, "text" => "unknown" }
    ]

    assert_invalid("blocks[0].steps[1].targets[0].text")
  end

  def test_duplicate_highlight
    @block["steps"][1]["targets"] = [
      { "line" => 8 },
      { "line" => 8 }
    ]

    assert_invalid("blocks[0].steps[1].targets[1]")
  end

  def test_missing_targets
    @block["steps"][1].delete("targets")
    assert_invalid("blocks[0].steps[1].targets")
  end

  def test_invalid_nested_code
    @block["code"]["language"] = "unknown"
    assert_invalid("blocks[0].code.language")
  end

  # 代入先・矢印の異常系

  def test_unknown_write
    @block["steps"][1]["writes"] = ["unknown"]
    assert_invalid("blocks[0].steps[1].writes[0]")
  end

  def test_duplicate_write
    @block["steps"][1]["writes"] = ["x", "x"]
    assert_invalid("blocks[0].steps[1].writes[1]")
  end

  def test_unknown_arrow_source
    @block["steps"][1]["arrows"][0]["from"] = "unknown"
    assert_invalid("blocks[0].steps[1].arrows[0].from")
  end

  def test_unknown_arrow_destination
    @block["steps"][1]["arrows"][0]["to"] = "unknown"
    assert_invalid("blocks[0].steps[1].arrows[0].to")
  end

  def test_self_arrow
    @block["steps"][1]["arrows"][0]["to"] = "num1"
    assert_invalid("blocks[0].steps[1].arrows[0]")
  end

  def test_duplicate_arrow
    @block["steps"][1]["arrows"] << {
      "from" => "num1",
      "to" => "x"
    }

    assert_invalid("blocks[0].steps[1].arrows[1]")
  end

  # ステップの異常系

  def test_initial_step_with_target
    @block["steps"][0]["targets"] = [
      { "line" => 8 }
    ]

    assert_invalid("blocks[0].steps[0].targets")
  end

  def test_initial_step_with_write
    @block["steps"][0]["writes"] = ["x"]
    assert_invalid("blocks[0].steps[0].writes")
  end

  def test_initial_step_with_arrow
    @block["steps"][0]["arrows"] = [
      { "from" => "num1", "to" => "x" }
    ]

    assert_invalid("blocks[0].steps[0].arrows")
  end

  def test_too_few_steps
    @block["steps"] = [@block["steps"][0]]
    assert_invalid("blocks[0].steps")
  end

  def test_too_many_steps
    @block["steps"] = Array.new(201, @block["steps"][0])
    assert_invalid("blocks[0].steps")
  end

  def test_invalid_step_type
    @block["steps"][1] = "invalid"
    assert_invalid("blocks[0].steps[1]")
  end

  # 表示設定・安全性の異常系

  def test_invalid_display_value
    @block["display"]["variables"] = "true"
    assert_invalid("blocks[0].display.variables")
  end

  def test_arrows_without_variables
    @block["display"]["variables"] = false
    assert_invalid("blocks[0].display.arrows")
  end

  def test_unknown_display_key
    @block["display"]["unknown"] = true
    assert_invalid("blocks[0].display.unknown")
  end

  def test_unknown_block_key
    @block["javascript"] = "alert(1)"
    assert_invalid("blocks[0].javascript")
  end

  def test_unknown_step_key
    @block["steps"][1]["javascript"] = "alert(1)"
    assert_invalid("blocks[0].steps[1].javascript")
  end

  def test_unknown_arrow_key
    @block["steps"][1]["arrows"][0]["onclick"] = "alert(1)"
    assert_invalid("blocks[0].steps[1].arrows[0].onclick")
  end

  def test_unknown_variable_key
    @block["variables"][0]["style"] = "invalid"
    assert_invalid("blocks[0].variables[0].style")
  end

  def test_errors_are_reset
    @block["title"] = ""

    validator = build_validator

    refute validator.valid?

    @block["title"] = "正常なタイトル"

    assert validator.valid?, validator.errors.inspect
    assert_empty validator.errors
  end

  private

  def build_validator
    Materials::Validator.new(
      {
        "version" => 1,
        "blocks" => [@block]
      }
    )
  end

  def assert_valid
    validator = build_validator

    assert validator.valid?, validator.errors.inspect
  end

  def assert_invalid(expected_path)
    validator = build_validator

    refute validator.valid?

    paths = validator.errors.map do |error|
      error[:path]
    end

    assert_includes(
      paths,
      expected_path,
      validator.errors.inspect
    )
  end

end
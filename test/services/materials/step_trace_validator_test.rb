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

  # ========================================
  # SP-09 配列・二重ループ教材
  # ========================================

  # 01. 一次元配列
  def test_one_dimensional_array
    @block["array"] = {
      "label" => "Data",
      "values" => [10, 20, 30]
    }

    @block["steps"][1]["array_focus"] = {
      "row" => 0,
      "column" => 1
    }

    @block["steps"][1]["array_visited"] = [
      [0, 0],
      [0, 1]
    ]

    assert_valid
  end

  # 02. 二次元配列
  def test_two_dimensional_array
    @block["array"] = sample_array

    @block["steps"][1]["array_focus"] = {
      "row" => 1,
      "column" => 0
    }

    @block["steps"][1]["array_visited"] = [
      [0, 0],
      [0, 1],
      [0, 2],
      [1, 0]
    ]

    assert_valid
  end

  # 03. 強調表示を省略する
  def test_array_without_highlights
    @block["array"] = sample_array

    assert_valid
  end

  # 04. 配列要素のデータ型
  def test_array_value_types
    @block["array"] = {
      "label" => "Data",
      "values" => [
        10,
        3.14,
        "文字列",
        nil,
        true,
        false
      ]
    }

    assert_valid
  end

  # 05. valuesとrowsを同時に指定
  def test_conflicting_array_dimensions
    @block["array"] = sample_array
    @block["array"]["values"] = [1, 2, 3]

    assert_invalid("blocks[0].array")
  end

  # 06. 配列の定義がない
  def test_array_focus_without_array
    @block["steps"][1]["array_focus"] = {
      "row" => 0,
      "column" => 0
    }

    assert_invalid(
      "blocks[0].steps[1].array_focus"
    )
  end

  # 07. 空の一次元配列
  def test_empty_array
    @block["array"] = {
      "label" => "Data",
      "values" => []
    }

    assert_invalid("blocks[0].array.values")
  end

  # 08. 列数が一致しない二次元配列
  def test_irregular_array_rows
    @block["array"] = {
      "label" => "Data",
      "rows" => [
        [1, 2, 3],
        [4, 5]
      ]
    }

    assert_invalid("blocks[0].array.rows[1]")
  end

  # 09. 不正な配列要素
  def test_invalid_array_cell
    @block["array"] = {
      "label" => "Data",
      "values" => [
        {"invalid" => 1}
      ]
    }

    assert_invalid("blocks[0].array.values[0]")
  end

  # 10. 強調対象が範囲外
  def test_array_focus_out_of_range
    @block["array"] = sample_array

    @block["steps"][1]["array_focus"] = {
      "row" => 2,
      "column" => 0
    }

    assert_invalid(
      "blocks[0].steps[1].array_focus"
    )
  end

  # 11. 負のインデックス
  def test_negative_array_index
    @block["array"] = sample_array

    @block["steps"][1]["array_focus"] = {
      "row" => 0,
      "column" => -1
    }

    assert_invalid(
      "blocks[0].steps[1].array_focus"
    )
  end

  # 12. 処理済みセルが範囲外
  def test_visited_cell_out_of_range
    @block["array"] = sample_array

    @block["steps"][1]["array_visited"] = [
      [0, 3]
    ]

    assert_invalid(
      "blocks[0].steps[1].array_visited[0]"
    )
  end

  # 13. 処理済みセルが重複
  def test_duplicate_visited_cells
    @block["array"] = sample_array

    @block["steps"][1]["array_visited"] = [
      [0, 0],
      [0, 0]
    ]

    assert_invalid(
      "blocks[0].steps[1].array_visited[1]"
    )
  end

  # 14. 実行前の処理対象
  def test_array_focus_in_initial_step
    @block["array"] = sample_array

    @block["steps"][0]["array_focus"] = {
      "row" => 0,
      "column" => 0
    }

    assert_invalid(
      "blocks[0].steps[0].array_focus"
    )
  end

  # 15. 実行前の処理済みセル
  def test_visited_cells_in_initial_step
    @block["array"] = sample_array

    @block["steps"][0]["array_visited"] = [
      [0, 0]
    ]

    assert_invalid(
      "blocks[0].steps[0].array_visited"
    )
  end

  # 16. コンパクト表示・STEP 0の省略
  def test_extended_display_settings
    @block["display"]["compact"] = true
    @block["display"]["trace_initial"] = false

    assert_valid
  end

  # 17. 不正な表示設定
  def test_invalid_compact_setting
    @block["display"]["compact"] = "true"

    assert_invalid(
      "blocks[0].display.compact"
    )
  end

  # 18. 配列のセル数上限
  def test_array_cell_limit
    @block["array"] = {
      "label" => "Data",
      "rows" => Array.new(20) {
        Array.new(20, 0)
      }
    }

    assert_invalid("blocks[0].array")
  end

  # 19. 未対応の配列キー
  def test_unknown_array_key
    @block["array"] = sample_array
    @block["array"]["unknown"] = true

    assert_invalid(
      "blocks[0].array.unknown"
    )
  end

  # 20. Validatorの再実行
  def test_array_validation_repeatability
    @block["array"] = sample_array

    validator = build_validator

    assert validator.valid?,
           validator.errors.inspect

    @block.delete("array")

    @block["steps"][1]["array_focus"] = {
      "row" => 0,
      "column" => 0
    }

    refute validator.valid?

    @block["steps"][1].delete("array_focus")

    assert validator.valid?,
           validator.errors.inspect
  end

  private

  def sample_array
    {
      "label" => "Data",
      "rows" => [
        [3, 5, 2],
        [4, 1, 6]
      ]
    }
  end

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
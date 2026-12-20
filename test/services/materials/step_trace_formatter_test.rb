require "minitest/autorun"
require "json"

require_relative "../../../app/services/materials/step_trace_formatter"

class StepTraceFormatterTest < Minitest::Test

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

  def format_block(block = base_block)
    Materials::StepTraceFormatter.new(block).format
  end

  # 01. 教材の基本情報
  def test_basic_information
    block = base_block
    result = format_block(block)

    assert_equal block["title"], result[:title]
    assert_equal block["code"], result[:code]
    assert_equal 4, result[:step_count]
    assert_equal 4, result[:steps].length
  end

  # 02. 表示設定の初期値
  def test_default_display_settings
    block = base_block
    block.delete("display")

    result = format_block(block)

    assert_equal true, result[:show_variables]
    assert_equal true, result[:show_arrows]
    assert_equal true, result[:show_trace_table]
  end

  # 03. ステップ情報
  def test_step_information
    block = base_block
    result = format_block(block)

    assert_equal [0, 1, 2, 3],
      result[:steps].map { |step| step[:index] }

    block["steps"].each_with_index do |step, index|
      formatted = result[:steps][index]

      assert_equal step["label"], formatted[:label]
      assert_equal step["explanation"], formatted[:explanation]
      assert_equal step["targets"], formatted[:targets]
    end
  end

  # 04. 変数ボックスの順序と値
  def test_variable_boxes
    result = format_block

    boxes = result[:steps][0][:boxes]

    assert_equal %w[num1 num2 x],
      boxes.map { |box| box[:id] }

    assert_equal [17, 32, 0],
      boxes.map { |box| box[:value] }

    assert_equal %w[17 32 0],
      boxes.map { |box| box[:display_value] }

    assert_equal [32, 17, 17],
      result[:steps][3][:boxes].map { |box| box[:value] }
  end

  # 05. 代入先の判定
  def test_written_variables
    result = format_block

    actual = result[:steps].map do |step|
      step[:boxes].select do |box|
        box[:written]
      end.map { |box| box[:id] }
    end

    assert_equal(
      [[], ["x"], ["num1"], ["num2"]],
      actual
    )
  end

  # 06. 値が変化しない場合も代入先として扱う
  def test_write_without_value_change
    block = base_block

    block["steps"][1]["values"]["x"] = 0

    box = format_block(block)[:steps][1][:boxes].find do |item|
      item[:id] == "x"
    end

    assert_equal 0, box[:value]
    assert_equal true, box[:written]
  end

  # 07. データ型に応じた表示
  def test_value_types
    cases = [
      [nil, "—", "unassigned"],
      ["001", '"001"', "string"],
      ["", '""', "string"],
      [true, "true", "boolean"],
      [false, "false", "boolean"],
      [17, "17", "number"],
      [3.14, "3.14", "number"]
    ]

    cases.each do |value, display_value, value_type|
      block = base_block
      block["steps"][0]["values"]["x"] = value

      box = format_block(block)[:steps][0][:boxes].find do |item|
        item[:id] == "x"
      end

      assert_equal display_value, box[:display_value]
      assert_equal value_type, box[:value_type]
    end
  end

  # 08. 矢印の方向
  def test_arrow_directions
    result = format_block

    assert_empty result[:steps][0][:arrows]

    actual = result[:steps].drop(1).map do |step|
      arrow = step[:arrows].first

      [arrow[:from], arrow[:to]]
    end

    assert_equal(
      [
        ["num1", "x"],
        ["num2", "num1"],
        ["x", "num2"]
      ],
      actual
    )
  end

  # 09. 変数ボックスの配置
  def test_box_positions
    result = format_block
    boxes = result[:steps][0][:boxes]

    boxes.each do |box|
      assert_operator box[:width], :>, 0
      assert_operator box[:height], :>, 0
      assert_operator box[:x], :>=, 0
      assert_operator box[:x] + box[:width], :<=, result[:width]

      assert_equal(
        box[:x] + box[:width] / 2,
        box[:center_x]
      )
    end

    boxes.each_cons(2) do |left, right|
      assert_operator(
        left[:x] + left[:width],
        :<,
        right[:x]
      )
    end
  end

  # 10. 矢印表示に必要な描画情報
  def test_arrow_geometry
    result = format_block

    result[:steps].drop(1).each do |step|
      arrow = step[:arrows].first

      refute_empty arrow[:path]
      refute_empty arrow[:head]

      assert_operator step[:height], :>,
        result[:steps][0][:height]
    end
  end

  # 11. 矢印だけを非表示にする
  def test_hidden_arrows
    block = base_block
    block["display"]["arrows"] = false

    result = format_block(block)

    assert_equal true, result[:show_variables]
    assert_equal false, result[:show_arrows]

    result[:steps].each do |step|
      assert_empty step[:arrows]
    end
  end

  # 12. 変数ボックスを非表示にする
  def test_hidden_variables
    block = base_block
    block["display"]["variables"] = false

    result = format_block(block)

    assert_equal false, result[:show_variables]
    assert_equal false, result[:show_arrows]

    result[:steps].each do |step|
      assert_empty step[:arrows]
    end

    refute_nil result[:trace_table]
  end

  # 13. トレース表だけを非表示にする
  def test_hidden_trace_table
    block = base_block
    block["display"]["trace_table"] = false

    result = format_block(block)

    assert_equal true, result[:show_variables]
    assert_equal true, result[:show_arrows]
    assert_equal false, result[:show_trace_table]
    assert_nil result[:trace_table]
  end

    # ========================================
  # SP-09 配列表示・Formatterテスト
  # ========================================

  # 15. 既存教材との互換性
  def test_without_array
    result = format_block

    assert_nil result[:array]
    assert_equal false, result[:compact]
    assert_equal true, result[:trace_initial]
    assert_equal 0, result[:trace_row_offset]

    result[:steps].each do |step|
      assert_nil step[:array_rows]
    end
  end


  # 16. 一次元配列の基本情報
  def test_one_dimensional_array
    block = base_block

    block["array"] = {
      "label" => "Data",
      "values" => [10, 20, 30]
    }

    result = format_block(block)

    assert_equal "Data", result[:array][:label]
    assert_equal 1, result[:array][:dimensions]
    assert_equal 1, result[:array][:row_count]
    assert_equal 3, result[:array][:column_count]

    cells = result[:steps][0][:array_rows][0]

    assert_equal %w[10 20 30],
      cells.map { |cell| cell[:display_value] }
  end


  # 17. 二次元配列の基本情報
  def test_two_dimensional_array
    block = array_test_block

    result = format_block(block)

    assert_equal 2, result[:array][:dimensions]
    assert_equal 2, result[:array][:row_count]
    assert_equal 3, result[:array][:column_count]

    values = result[:steps][0][:array_rows].map do |row|
      row.map { |cell| cell[:value] }
    end

    assert_equal(
      [[3, 5, 2], [4, 1, 6]],
      values
    )
  end


  # 18. 1行だけの二次元配列
  def test_single_row_two_dimensional_array
    block = base_block

    block["array"] = {
      "label" => "Data",
      "rows" => [[1, 2, 3]]
    }

    result = format_block(block)

    assert_equal 2, result[:array][:dimensions]
    assert_equal 1, result[:array][:row_count]
  end


  # 19. 処理対象セル
  def test_array_focus
    block = array_test_block

    block["steps"][1]["array_focus"] = {
      "row" => 1,
      "column" => 0
    }

    cells = format_block(block)[:steps][1][:array_rows].flatten

    focused = cells.select do |cell|
      cell[:focused]
    end

    assert_equal 1, focused.length
    assert_equal 1, focused[0][:row]
    assert_equal 0, focused[0][:column]
    assert_equal "4", focused[0][:display_value]
  end


  # 20. 処理済みセル
  def test_array_visited
    block = array_test_block

    block["steps"][1]["array_visited"] = [
      [0, 0],
      [0, 1],
      [1, 0]
    ]

    cells = format_block(block)[:steps][1][:array_rows].flatten

    visited = cells.select do |cell|
      cell[:visited]
    end

    assert_equal(
      [[0, 0], [0, 1], [1, 0]],
      visited.map { |cell| [cell[:row], cell[:column]] }
    )
  end


  # 21. 処理対象と処理済みの共存
  def test_array_focus_and_visited
    block = array_test_block

    block["steps"][1]["array_focus"] = {
      "row" => 1,
      "column" => 0
    }

    block["steps"][1]["array_visited"] = [
      [1, 0]
    ]

    cell =
      format_block(block)[:steps][1][:array_rows][1][0]

    assert_equal true, cell[:focused]
    assert_equal true, cell[:visited]
  end


  # 22. 配列要素のデータ型
  def test_array_value_types
    block = base_block

    block["array"] = {
      "label" => "Data",
      "values" => [
        nil, true, false, "001", 3.14
      ]
    }

    cells =
      format_block(block)[:steps][0][:array_rows][0]

    assert_equal(
      ["—", "true", "false", '"001"', "3.14"],
      cells.map { |cell| cell[:display_value] }
    )

    assert_equal(
      ["unassigned", "boolean", "boolean", "string", "number"],
      cells.map { |cell| cell[:value_type] }
    )
  end


  # 23. ステップごとの独立性
  def test_array_step_independence
    block = array_test_block

    block["steps"][1]["array_focus"] = {
      "row" => 0,
      "column" => 1
    }

    result = format_block(block)

    refute result[:steps][0][:array_rows][0][1][:focused]

    assert result[:steps][1][:array_rows][0][1][:focused]

    refute result[:steps][2][:array_rows][0][1][:focused]
  end


  # 24. コンパクト表示とSTEP 0省略
  def test_extended_display_settings
    block = base_block

    block["display"]["compact"] = true
    block["display"]["trace_initial"] = false

    result = format_block(block)

    assert_equal true, result[:compact]
    assert_equal false, result[:trace_initial]
    assert_equal 1, result[:trace_row_offset]

    # トレース表だけSTEP 0を省略する
    assert_equal 4, result[:step_count]

    assert_equal(
      [0, 1, 2, 3],
      result[:steps].map { |step| step[:index] }
    )

    assert_equal(
      [1, 2, 3],
      result[:trace_table]["rows"].map do |row|
        row[0]
      end
    )
  end


  # 25. STEP 0省略時の強調位置
  def test_trace_highlights_without_initial_step
    block = base_block

    block["display"]["trace_initial"] = false

    table = format_block(block)[:trace_table]

    assert_equal(
      [
        {"row" => 0, "column" => 4, "variant" => "focus"},
        {"row" => 1, "column" => 2, "variant" => "focus"},
        {"row" => 2, "column" => 3, "variant" => "focus"}
      ],
      table["highlights"]
    )
  end


  # 26. 配列情報の再実行・元データ保持
  def test_array_repeatability
    block = array_test_block

    original = Marshal.load(
      Marshal.dump(block)
    )

    formatter =
      Materials::StepTraceFormatter.new(block)

    first = formatter.format
    second = formatter.format

    assert_equal first, second
    assert_equal original, block
  end


  # SP-09 テスト用配列データ
  def array_test_block
    block = base_block

    block["array"] = {
      "label" => "Data",
      "rows" => [
        [3, 5, 2],
        [4, 1, 6]
      ]
    }

    block
  end

  # 14. 再実行時の結果と元データの保持
  def test_repeatability
    block = base_block
    original = Marshal.load(Marshal.dump(block))

    formatter = Materials::StepTraceFormatter.new(block)

    first = formatter.format
    second = formatter.format

    assert_equal first, second
    assert_equal original, block
  end

end
module Materials
  class StepTraceFormatter

    BOX_WIDTH = 112
    BOX_GAP = 24
    BOX_TOP = 30
    BOX_HEIGHT = 64
    MARGIN = 16
    ARROW_GAP = 24

    def initialize(block)
      @block = block
      @variables = block.fetch("variables")
      @steps = block.fetch("steps")
      @display = block.fetch("display", {})

      @array = block["array"]

      @array_rows =
        if @array.nil?
          nil
        elsif @array.key?("values")
          [@array.fetch("values")]
        else
          @array.fetch("rows")
        end
    end

    def format
      show_variables = @display.fetch("variables", true)

      {
        title: @block.fetch("title"),
        code: @block.fetch("code"),
        show_variables: show_variables,
        show_arrows: show_variables &&
          @display.fetch("arrows", true),
        show_trace_table:
          @display.fetch("trace_table", true),

        compact:
          @display.fetch("compact", false),

        trace_initial:
          @display.fetch("trace_initial", true),

        trace_row_offset: trace_row_offset,

        array: build_array_metadata,

        width: diagram_width,
        step_count: @steps.length,
        steps: build_steps,
        trace_table: build_trace_table
      }
    end

    private

    # ========================================
    # SP-09 配列の基本情報
    # ========================================

    def build_array_metadata

      return nil unless @array_rows

      {
        label: @array.fetch("label"),

        dimensions:
          @array.key?("values") ? 1 : 2,

        row_count: @array_rows.length,

        column_count: @array_rows.first.length
      }

    end


    # ========================================
    # 各ステップの配列表示データ
    # ========================================

    def build_array_rows(step)

      return nil unless @array_rows

      focus = step["array_focus"]

      visited = step.fetch(
        "array_visited", []
      ).each_with_object({}) do |position, result|

        result[position] = true

      end

      @array_rows.each_with_index.map do |row, row_index|

        row.each_with_index.map do |value, column_index|

          position = [
            row_index,
            column_index
          ]

          focused =
            !focus.nil? &&
            focus["row"] == row_index &&
            focus["column"] == column_index

          {
            row: row_index,

            column: column_index,

            value: value,

            display_value: format_value(value),

            value_type: value_type(value),

            focused: focused,

            visited: visited.key?(position)
          }

        end

      end

    end


    # ========================================
    # トレース表の開始STEP
    # ========================================

    def trace_row_offset

      @display.fetch("trace_initial", true) ? 0 : 1

    end
    # ステップ実行データからトレース表を自動生成する
    def build_trace_table
      return nil unless @display.fetch("trace_table", true)

      headers = ["STEP", "実行行"] +
        @variables.map { |variable| variable.fetch("label") }

      rows = []
      highlights = []

      @steps.each_with_index do |step, step_index|

        next if step_index < trace_row_offset

        row_index = rows.length

        values = step.fetch("values")
        writes = step.fetch("writes", [])

        row = [
          step_index,
          format_trace_line_numbers(step)
        ]

        @variables.each_with_index do |variable, variable_index|
          id = variable.fetch("id")
          value = values.fetch(id)

          row << format_value(value)

          if writes.include?(id)
            highlights << {
              "row" => row_index,
              "column" => variable_index + 2,
              "variant" => "focus"
            }
          end
        end

        rows << row
      end

      {
        "type" => "table",
        "style" => "trace",
        "format" => "plain",
        "caption" => "トレース表",
        "headers" => headers,
        "rows" => rows,
        "alignments" => Array.new(headers.length, "center"),
        "highlights" => highlights
      }
    end

    # 強調対象から実行行の表示文字列を生成する
    def format_trace_line_numbers(step)
      line_numbers = step.fetch("targets").map do |target|
        target.fetch("line")
      end.uniq

      return "—" if line_numbers.empty?

      line_numbers.map do |number|
        number.to_s.rjust(2, "0")
      end.join(", ")
    end

    def diagram_width
      MARGIN * 2 +
        @variables.length * BOX_WIDTH +
        (@variables.length - 1) * BOX_GAP
    end

    def build_steps
      @steps.each_with_index.map do |step, index|

        boxes = build_boxes(step)
        arrows = build_arrows(step, boxes)

        {
          index: index,
          label: step.fetch("label"),
          explanation: step.fetch("explanation"),
          targets: step.fetch("targets"),
          boxes: boxes,
          arrows: arrows,
          array_rows: build_array_rows(step),
          height: diagram_height(arrows)
        }

      end
    end

    def build_boxes(step)
      values = step.fetch("values")
      writes = step.fetch("writes", [])

      @variables.each_with_index.map do |variable, index|

        id = variable.fetch("id")
        value = values.fetch(id)

        x = MARGIN + index * (BOX_WIDTH + BOX_GAP)

        {
          id: id,
          label: variable.fetch("label"),
          value: value,
          display_value: format_value(value),
          value_type: value_type(value),
          written: writes.include?(id),
          x: x,
          y: BOX_TOP,
          width: BOX_WIDTH,
          height: BOX_HEIGHT,
          center_x: x + BOX_WIDTH / 2
        }

      end
    end

    def build_arrows(step, boxes)
      return [] unless @display.fetch("variables", true)
      return [] unless @display.fetch("arrows", true)

      box_map = boxes.each_with_object({}) do |box, result|
        result[box[:id]] = box
      end

      step.fetch("arrows", []).each_with_index.map do |arrow, index|

        source = box_map.fetch(arrow.fetch("from"))
        destination = box_map.fetch(arrow.fetch("to"))

        start_x = source[:center_x]
        end_x = destination[:center_x]

        start_y = BOX_TOP + BOX_HEIGHT
        route_y = start_y + ARROW_GAP * (index + 1)

        {
          from: source[:id],
          to: destination[:id],
          from_label: source[:label],
          to_label: destination[:label],

          path: "M #{start_x} #{start_y} " \
                "V #{route_y} " \
                "H #{end_x} " \
                "V #{start_y + 4}",

          head: "#{end_x - 5},#{start_y + 12} " \
                "#{end_x},#{start_y + 3} " \
                "#{end_x + 5},#{start_y + 12}"
        }

      end
    end

    def diagram_height(arrows)
      BOX_TOP + BOX_HEIGHT +
        ARROW_GAP * arrows.length + 16
    end

    def format_value(value)
      case value
      when NilClass
        "—"
      when String
        value.inspect
      else
        value.to_s
      end
    end

    def value_type(value)
      case value
      when NilClass
        "unassigned"
      when String
        "string"
      when TrueClass, FalseClass
        "boolean"
      else
        "number"
      end
    end

  end
end
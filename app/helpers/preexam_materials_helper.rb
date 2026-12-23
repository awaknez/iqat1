module PreexamMaterialsHelper

  OPTION_NUMBERS = %w[
    ⓪ ① ② ③ ④ ⑤ ⑥ ⑦ ⑧ ⑨
    ⑩ ⑪ ⑫ ⑬ ⑭ ⑮ ⑯ ⑰ ⑱ ⑲ ⑳
  ].freeze

  def preexam_option_label(option_key)

    number = option_key.to_i

    if number.between?(0, 20)
      OPTION_NUMBERS[number]
    else
      option_key.to_s
    end

  end

end
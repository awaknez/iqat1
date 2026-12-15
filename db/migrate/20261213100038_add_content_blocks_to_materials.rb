class AddContentBlocksToMaterials < ActiveRecord::Migration[6.1]
  def change
    add_column :questions, :content_blocks, :jsonb, null: true
    add_column :choices, :content_blocks, :jsonb, null: true
    add_column :choices, :commentary_blocks, :jsonb, null: true
    add_column :answers, :content_blocks, :jsonb, null: true
  end
end
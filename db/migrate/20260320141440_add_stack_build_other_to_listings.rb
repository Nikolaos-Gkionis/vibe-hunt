class AddStackBuildOtherToListings < ActiveRecord::Migration[8.1]
  def change
    add_column :listings, :stack_build_other, :string
  end
end

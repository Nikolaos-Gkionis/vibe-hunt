class AddStackBuildToListings < ActiveRecord::Migration[8.1]
  def change
    add_column :listings, :stack_build, :string, null: false, default: "not_specified"
  end
end

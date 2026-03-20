class AddRatingToComments < ActiveRecord::Migration[8.1]
  def change
    add_column :comments, :rating, :integer
  end
end

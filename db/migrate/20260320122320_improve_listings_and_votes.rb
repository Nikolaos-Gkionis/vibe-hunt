class ImproveListingsAndVotes < ActiveRecord::Migration[8.1]
  def change
    change_column_default :listings, :kind, from: nil, to: "app"
    change_column_null :listings, :kind, false

    change_column_default :listings, :tier, from: nil, to: "free"
    change_column_null :listings, :tier, false

    change_column_default :listings, :state, from: nil, to: "draft"
    change_column_null :listings, :state, false

    change_column_default :listings, :ai_assisted, from: nil, to: false
    change_column_null :listings, :ai_assisted, false

    change_column_default :listings, :bump_count, from: nil, to: 0
    change_column_null :listings, :bump_count, false

    change_column_null :listings, :name, false
    change_column_null :listings, :slug, false
    change_column_null :listings, :url, false
    change_column_null :listings, :format_category, false

    add_index :listings, :slug, unique: true
    add_index :listings, :format_category
    add_index :listings, :state
    add_index :listings, %i[state expires_at]

    add_index :votes, %i[user_id listing_id], unique: true
  end
end

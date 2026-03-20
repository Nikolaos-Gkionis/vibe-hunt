class CreateListings < ActiveRecord::Migration[8.1]
  def change
    create_table :listings do |t|
      t.references :user, null: false, foreign_key: true
      t.string :kind
      t.string :name
      t.string :slug
      t.string :url
      t.string :tagline
      t.text :description
      t.string :format_category
      t.string :tier
      t.string :state
      t.boolean :ai_assisted
      t.text :ai_disclosure_note
      t.text :partner_attestation_note
      t.datetime :published_at
      t.datetime :expires_at
      t.string :polar_checkout_id
      t.string :polar_order_id
      t.string :polar_event_id
      t.string :vibe_check_status
      t.text :vibe_check_result
      t.datetime :last_bumped_at
      t.integer :bump_count

      t.timestamps
    end
  end
end

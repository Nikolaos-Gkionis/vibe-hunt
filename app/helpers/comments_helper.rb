module CommentsHelper
  def comment_rating_stars(rating)
    n = rating.to_i
    return "".html_safe if n < 1 || n > 5

    tag.span(class: "vh-star-rating", role: "img", "aria-label": "#{n} out of 5 stars") do
      safe_join((1..5).map do |i|
        tag.span(i <= n ? "★" : "☆", class: i <= n ? "vh-star vh-star--on" : "vh-star vh-star--off")
      end)
    end
  end
end

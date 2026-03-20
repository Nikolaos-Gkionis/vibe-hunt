# frozen_string_literal: true

# Loads static demo apps from +data/ux_apps.json+ (see +meta+ in that file).
class UxAppsCatalog
  PATH = Rails.root.join("data/ux_apps.json")

  class << self
    # All demo rows, in file order. Reloads when the JSON file changes (handy in dev).
    def apps
      return [] unless PATH.exist?

      mtime = File.mtime(PATH)
      if @cached_mtime != mtime
        @cached_mtime = mtime
        data = JSON.parse(PATH.read)
        @cached_apps = (data["apps"] || []).map { UxAppListing.new(_1) }
      end
      @cached_apps
    end

    def find_by_slug(slug)
      apps.find { |a| a.slug == slug.to_s }
    end
  end
end

# frozen_string_literal: true

require Rails.root.join("app/lib/sensemaker")
require Rails.root.join("app/lib/sensemaker/script_registry")
require Rails.root.join("app/lib/sensemaker/backend")
require Rails.root.join("lib/sensemaker_ext/paths")
require Rails.root.join("lib/sensemaker_ext/backend/python")
require Rails.root.join("lib/sensemaker_ext/script_registrations")

module SensemakerExt
  module Loader
    module_function

    def enabled?
      @enabled == true
    end

    def install!
      SensemakerExt::ScriptRegistrations.register!
      Sensemaker::Backend.register(:python, "SensemakerExt::Backend::Python")
      @enabled = true
    end
  end
end

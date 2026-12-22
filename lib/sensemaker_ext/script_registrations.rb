# frozen_string_literal: true

module SensemakerExt
  module ScriptRegistrations
    module_function

    def register!
      Sensemaker::ScriptRegistry.register(
        "health_check",
        backend: :python,
        logical_name: :health_check,
        publishable: false,
        internal: false,
        requires_input: false,
        prep_steps: [],
        i18n_key: "health_check",
        output_flag: :output_file,
        artefact_config: {
          output_basename: ->(_job) { "health-check.txt" },
          output_suffixes: [],
          default_input_path: nil,
          input_suffixes: []
        },
        model_flags: [{ role: :primary, flag: "--model_name" }],
        cli_name: "sensemaking-health-check"
      )

      Sensemaker::ScriptRegistry.register(
        "categorize",
        backend: :python,
        logical_name: :categorize,
        publishable: false,
        internal: false,
        requires_input: true,
        prep_steps: [],
        i18n_key: "categorize",
        output_flag: :output_file,
        artefact_config: {
          # categorization_runner writes these under --output_dir (see tools README).
          output_basename: ->(_job) { "categorized" },
          output_suffixes: %w[
            _with_other.csv
            _with_other_filtered.csv
            _without_other.csv
            _without_other_filtered.csv
            _with_other_topic_tree.txt
          ],
          default_input_path: ->(job) {
            File.join(Sensemaker::Paths.job_directory(job), "input.csv")
          },
          input_suffixes: []
        },
        model_flags: [{ role: :primary, flag: "--model_name" }],
        cli_name: "sensemaking-categorize"
      )

      Sensemaker::ScriptRegistry.register(
        "bridge_scores",
        backend: :python,
        logical_name: :advanced,
        publishable: false,
        internal: true,
        requires_input: true,
        prep_steps: ["categorize"],
        i18n_key: "bridge_scores",
        output_flag: :output_file,
        artefact_config: {
          output_basename: ->(_job) { "bridging_scores.csv" },
          output_suffixes: [],
          default_input_path: lambda { |job|
            File.join(
              Sensemaker::Paths.job_directory(job),
              "categorized_without_other_filtered.csv"
            )
          },
          input_suffixes: []
        },
        model_flags: [{ role: :primary, flag: "--model_name" }],
        cli_name: "sensemaking-bridge-scores"
      )

      Sensemaker::ScriptRegistry.register(
        "report_text",
        backend: :python,
        logical_name: :summary,
        publishable: false,
        internal: false,
        requires_input: true,
        prep_steps: ["bridge_scores"],
        i18n_key: "report_text",
        output_flag: :output_file,
        artefact_config: {
          # generate_report_text writes both files under --output_dir (see tools README).
          output_basename: ->(_job) { "report_data" },
          output_suffixes: %w[.json _with_opinions.json],
          default_input_path: lambda { |job|
            File.join(Sensemaker::Paths.job_directory(job), "bridging_scores.csv")
          },
          input_suffixes: []
        },
        model_flags: [{ role: :primary, flag: "--model_name" }],
        cli_name: "sensemaking-report-text"
      )

      Sensemaker::ScriptRegistry.register(
        "propositions",
        backend: :python,
        logical_name: :propositions,
        publishable: false,
        internal: false,
        requires_input: true,
        requires_llm: true,
        prep_steps: ["categorize"],
        i18n_key: "propositions",
        output_flag: :output_file,
        artefact_config: {
          output_basename: ->(_job) { "world_model.pkl" },
          output_suffixes: [],
          default_input_path: lambda { |job|
            File.join(Sensemaker::Paths.job_directory(job), "categorized")
          },
          input_suffixes: []
        },
        model_flags: [{ role: :primary, flag: "--model_name" }],
        cli_name: "sensemaking-propositions"
      )

      Sensemaker::ScriptRegistry.register(
        "refine_propositions",
        backend: :python,
        logical_name: :refine_propositions,
        publishable: false,
        internal: false,
        requires_input: true,
        requires_llm: true,
        prep_steps: ["propositions"],
        i18n_key: "refine_propositions",
        output_flag: :output_file,
        artefact_config: {
          output_basename: ->(_job) { "refined_world_model.pkl" },
          output_suffixes: [],
          default_input_path: lambda { |job|
            File.join(Sensemaker::Paths.job_directory(job), "world_model.pkl")
          },
          input_suffixes: []
        },
        cli_name: "sensemaking-refine-propositions",
        model_flags: [
          { role: :fast, flag: "--simulated_jury_model_name" },
          { role: :primary, flag: "--nuanced_propositions_model_name" }
        ]
      )

      Sensemaker::ScriptRegistry.register(
        "ranked_propositions",
        backend: :python,
        logical_name: :ranked_propositions,
        publishable: false,
        internal: false,
        requires_input: true,
        requires_llm: false,
        prep_steps: ["refine_propositions"],
        i18n_key: "ranked_propositions",
        output_flag: :output_file,
        artefact_config: {
          output_basename: ->(_job) { "final_propositions_by_topic.csv" },
          output_suffixes: [],
          default_input_path: lambda { |job|
            File.join(Sensemaker::Paths.job_directory(job), "refined_world_model.pkl")
          },
          input_suffixes: []
        },
        cli_name: "sensemaking-world-model"
      )

      Sensemaker::ScriptRegistry.register(
        "report_ui",
        backend: :python,
        logical_name: :report,
        publishable: true,
        internal: false,
        requires_input: true,
        requires_llm: false,
        prep_steps: ["report_text"],
        i18n_key: "report_ui",
        output_flag: :output_file,
        config_schema_path: -> { SensemakerExt::Paths.report_builder_config_schema },
        artefact_config: {
          output_basename: ->(_job) { "report.html" },
          output_suffixes: [],
          default_input_path: lambda { |job|
            File.join(Sensemaker::Paths.job_directory(job), "report_data")
          },
          input_suffixes: %w[.json],
          additional_input_scripts: %w[bridge_scores]
        },
        cli_name: nil
      )
    end

    def python_cli_for(script)
      registry = Sensemaker::ScriptRegistry.instance_variable_get(:@registry)
      config = registry&.[](script.to_s)
      return unless config && config[:backend] == :python

      config[:cli_name]
    end
  end
end

module RubyDiver
  module Util
    # Define JobConfig as an immutable Data object (Ruby 3.2+)
    JobConfig = Data.define(
      :source_dir, :destination_dir, :extensions,
      :preserve_structure, :dry_run, :move_mode,
      :min_size, :max_size, :after_date, :before_date,
      :verify_hash, :verify_date, :archive_mode,
      :filename_pattern
    ) do
      def initialize(source_dir:, destination_dir:, extensions_str:, **options)
        super(
          source_dir: File.expand_path(source_dir),
          destination_dir: File.expand_path(destination_dir),
          extensions: normalize_extensions(extensions_str),
          preserve_structure: !!options[:preserve_structure],
          dry_run: !!options[:dry_run],
          move_mode: !!options[:move_mode],
          min_size: options[:min_size].to_i,
          max_size: options[:max_size],
          after_date: options[:after_date],
          before_date: options[:before_date],
          verify_hash: !!options[:verify_hash],
          verify_date: !!options[:verify_date],
          archive_mode: !!options[:archive_mode],
          filename_pattern: options[:filename_pattern]
        )
      end

      def max_size_present?
        !max_size.nil? && max_size > 0
      end

      def zip_path
        destination_dir.downcase.end_with?('.zip') ? destination_dir : "#{destination_dir}.zip"
      end

      private

      def normalize_extensions(str)
        str.to_s.split(',')
               .map { |ext| ext.strip.delete_prefix('.') }
               .reject(&:empty?)
               .map { |ext| ".#{ext.downcase}" }
      end
    end
  end
end

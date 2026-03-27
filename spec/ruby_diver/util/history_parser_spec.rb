require 'spec_helper'
require 'ruby_diver/util/history_parser'
require 'fileutils'
require 'tmpdir'

RSpec.describe RubyDiver::Util::HistoryParser do
  describe '.parse_logs' do
    let(:tmp_dir) { Dir.mktmpdir('history_parser_test') }

    after do
      FileUtils.remove_entry(tmp_dir)
    end

    it 'returns empty arrays if directory does not exist' do
      dates, rows = described_class.parse_logs('/non/existent/path')
      expect(dates).to eq([])
      expect(rows).to eq({})
    end

    it 'parses a well-formed log file correctly' do
      # Create a fake log file matching the regex pattern
      log_file = File.join(tmp_dir, 'extract_audit_20231015_143000.log')
      File.write(log_file, <<~LOG)
        RubyDiver Extraction Audit Log
        Started: 2023-10-15 14:30:00 -0400
        ----------------------------------------
        [14:30:01] COPIED: /src/file.txt -> /dest/file.txt | Size: 10 B | Mod: 2023-10-15 14:00
        [14:30:02] SKIPPED (Duplicate): /src/dup.txt
        [14:30:03] ERROR: /src/bad.txt - Permission denied
      LOG

      dates, rows = described_class.parse_logs(tmp_dir)

      # Extract the date string generated from the filename '20231015' -> '2023-10-15'
      expected_date = '2023-10-15'
      expect(dates).to eq([[expected_date]])

      date_rows = rows[expected_date]
      expect(date_rows.size).to eq(3)

      # Check the COPIED row
      expect(date_rows[0]).to eq(["14:30:01", "✅ OK", "file.txt", "Success", "10 B", "2023-10-15 14:00"])
      
      # Check the SKIPPED row
      expect(date_rows[1]).to eq(["14:30:02", "⏭️ SKIP", "dup.txt", "Skipped", "?", "?"])
      
      # Check the ERROR row
      expect(date_rows[2]).to eq(["14:30:03", "❌ ERR", "bad.txt", "Error", "?", "?"])
    end
  end
end

require 'spec_helper'
require 'ruby_diver/util/formatter'
require 'fileutils'
require 'tmpdir'

RSpec.describe RubyDiver::Util::Formatter do
  describe '.format_bytes' do
    it 'formats bytes correctly' do
      expect(described_class.format_bytes(nil)).to eq('0 B')
      expect(described_class.format_bytes(0)).to eq('0 B')
      expect(described_class.format_bytes(500)).to eq('500 B')
      expect(described_class.format_bytes(1024)).to eq('1.00 KB')
      expect(described_class.format_bytes(1536)).to eq('1.50 KB')
      expect(described_class.format_bytes(1048576)).to eq('1.00 MB')
      expect(described_class.format_bytes(1073741824)).to eq('1.00 GB')
    end
  end

  describe '.format_time' do
    it 'formats time correctly' do
      time = Time.new(2023, 10, 15, 14, 30, 0)
      expect(described_class.format_time(time)).to eq('2023-10-15 14:30')
    end

    it 'returns empty string for invalid input' do
      expect(described_class.format_time(nil)).to eq('')
      expect(described_class.format_time("string")).to eq('')
    end
  end

  describe '.file_stats' do
    let(:tmp_dir) { Dir.mktmpdir('formatter_test') }
    let(:file_path) { File.join(tmp_dir, 'test.txt') }

    after do
      FileUtils.remove_entry(tmp_dir)
    end

    it 'returns formatted stats for existing file' do
      File.write(file_path, 'hello world') # 11 bytes
      size_str, time_str = described_class.file_stats(file_path)
      
      expect(size_str).to eq('11 B')
      expect(time_str).to match(/\d{4}-\d{2}-\d{2} \d{2}:\d{2}/)
    end

    it 'returns fallback array for missing file' do
      size_str, time_str = described_class.file_stats(File.join(tmp_dir, 'missing.txt'))
      
      expect(size_str).to eq('?')
      expect(time_str).to eq('?')
    end
  end
end

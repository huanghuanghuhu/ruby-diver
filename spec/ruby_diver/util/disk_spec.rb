require 'spec_helper'
require 'ruby_diver/util/disk'
require 'tmpdir'

RSpec.describe RubyDiver::Util::Disk do
  describe '.available_bytes' do
    let(:tmp_dir) { Dir.mktmpdir('disk_test') }
    
    after do
      FileUtils.remove_entry(tmp_dir)
    end

    it 'returns a numeric value representing available bytes' do
      # This performs a real OS call on the test runner's system
      bytes = described_class.available_bytes(tmp_dir)
      expect(bytes).to be > 0
      expect(bytes).to be_a(Numeric)
    end

    context 'when df -k command fails on mac/linux' do
      before do
        stub_const("RbConfig::CONFIG", { 'host_os' => 'darwin' })
        allow(described_class).to receive(:`).and_raise(StandardError)
      end

      it 'returns Infinity as a fallback' do
        expect(described_class.available_bytes(tmp_dir)).to eq(Float::INFINITY)
      end
    end

    context 'when OS is unknown' do
      before do
        stub_const("RbConfig::CONFIG", { 'host_os' => 'unknown_os' })
      end

      it 'returns Infinity' do
        expect(described_class.available_bytes(tmp_dir)).to eq(Float::INFINITY)
      end
    end
  end
end

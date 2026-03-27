module RubyDiver
  module UI
    class ViewModel
      module Util
        def t(key)
          RubyDiver::Util::I18n.t(@language, key)
        end

        def time_to_hash(time)
          {year: time.year, mon: time.month, mday: time.day, hour: time.hour, min: time.min, sec: time.sec}
        end

        def hash_to_time(hash)
          Time.new(hash[:year], hash[:mon], hash[:mday], hash[:hour] || 0, hash[:min] || 0, hash[:sec] || 0)
        end

        def sync_ui(&block)
          if Thread.current == Thread.main
            block.call
          else
            Glimmer::LibUI.queue_main(&block)
          end
        end

        def set_status(text)
          sync_ui { self.status_text = text.to_s }
        end

        def set_progress(val)
          sync_ui { self.progress_value = val.to_i }
        end
      end
    end
  end
end

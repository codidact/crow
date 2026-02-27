require 'parse-cron'
require 'active_support/duration'
require 'action_view/helpers/date_helper'
require 'yaml'

user_name = 'qpixel'

raw_crontab = `crontab -l -u #{user_name}`

def utc_strlen(time = Time.now)
  time.utc.to_s.length
end

class DateDiff
  include ActionView::Helpers::DateHelper

  def initialize(start_date, end_date)
    @diff = end_date - start_date
  end

  def between
    ActiveSupport::Duration.build(@diff)
  end

  def humanize(now = Time.now)
    distance_of_time_in_words(now, now + @diff)
  end
end

now = Time.now

gem_path = "#{Gem.path.first}/gems"

i18n_gem_path = Dir.children(gem_path)
                   .select { |n| n.start_with?('rails-i18n') }
                   .first

i18n_locale_path = "#{gem_path}/#{i18n_gem_path}/rails/locale"

i18n_locale = YAML.load_file("#{i18n_locale_path}/en.yml")

I18n.backend.store_translations(:en, datetime: i18n_locale['en']['datetime'])

raw_crontab.split(/\n/)
           .map(&:strip)
           .reject { |l| l.empty? || l.start_with?('#') }
           .each do |line|
             line_fields = line.split(' ')
             job_schedule = line_fields[0..4].join(' ')
             parsed_schedule = CronParser.new(job_schedule)
             last_run_at = parsed_schedule.last
             next_run_at = parsed_schedule.next
             interval = DateDiff.new(last_run_at, next_run_at).humanize(now)
             between_runs = ActiveSupport::Duration.build(next_run_at - last_run_at)
             sep_repeat = [last_run_at, next_run_at].map { |t| utc_strlen(t) }
                                                    .max
             info = <<~SEP
             Schedule: #{job_schedule}
             Interval: #{interval}
             Last run: #{last_run_at}
             Next run: #{next_run_at}
             ==========#{'=' * sep_repeat}
             SEP
             
             print info
           end

exit

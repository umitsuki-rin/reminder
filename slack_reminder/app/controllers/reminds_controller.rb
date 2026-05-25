class RemindsController < ApplicationController
  require 'remind_scheduler'

  before_action :authenticate_user!
  before_action :set_remind, only: [:show, :edit, :update, :destroy, :copy]

  def index
    if params[:sort].present? && User::SORT_OPTIONS.include?(params[:sort])
      current_user.update!(default_sort: params[:sort])
      redirect_to root_path and return
    end
    @sort = current_user.default_sort
    order = case @sort
            when "date_desc"    then { start_at: :desc }
            when "created_desc" then { id: :desc }
            when "created_asc"  then { id: :asc }
            else                     { start_at: :asc }
            end
    @reminds = Remind.where(user_id: current_user.id).order(order)
  end

  def show
  end

  def new
    @remind = Remind.new
    if params[:copy_from].present?
      source = Remind.find_by(id: params[:copy_from], user_id: current_user.id)
      if source
        @remind.assign_attributes(
          source.attributes.slice(
            'start_at', 'snooze_flag', 'snooze_time', 'group_id',
            'recurrence_type', 'recurrence_days_of_week', 'recurrence_week_of_month',
            'recurrence_day_of_month', 'recurrence_end_date', 'recurrence_skip_holidays'
          )
        )
        @remind.title = "#{source.title}（コピー）"
        @remind.recurrence_type = 'none'
        reminder_time = @remind.build_reminder_time
        if source.reminder_time
          reminder_time.assign_attributes(
            source.reminder_time.attributes.except('id', 'remind_id', 'created_at', 'updated_at')
          )
        else
          apply_user_default_reminder_times(reminder_time)
        end
      else
        reminder_time = @remind.build_reminder_time
        apply_user_default_reminder_times(reminder_time)
      end
    else
      reminder_time = @remind.build_reminder_time
      apply_user_default_reminder_times(reminder_time)
    end
    @groups = current_user.groups
  end

  def create
    start_at = combine_date_and_time(remind_params[:start_at_date], remind_params[:start_at_time])
    @remind = Remind.new(remind_params.merge(user_id: current_user.id, start_at: start_at))

    ActiveRecord::Base.transaction do
      @remind.creator_id = current_user.id if @remind.group_id.present?
      @remind.save!

      # グループ指定時：他のメンバーにも独立したコピーを作成
      if @remind.group_id.present?
        group = Group.find(@remind.group_id)
        group.users.where.not(id: current_user.id).each do |member|
          member_remind = @remind.dup
          member_remind.user_id = member.id
          member_remind.save!
          if @remind.reminder_time
            new_rt = @remind.reminder_time.dup
            new_rt.remind_id = member_remind.id
            new_rt.save!
          else
            member_remind.build_reminder_time.save!
          end
          RemindScheduler.schedule(member_remind)
        end
      end
    end

    RemindScheduler.schedule(@remind)
    flash.now[:notice] = t('.success')
  rescue ActiveRecord::RecordInvalid => e
    record_invalid_handler(e)
  end

  def edit
    @remind.build_reminder_time unless @remind.reminder_time
    @groups = current_user.groups
  end

  def update
    ActiveRecord::Base.transaction do
      if @remind.group_remind? && @remind.created_by?(current_user)
        # 作成者：共有フィールドを全コピーへ伝播
        start_at = combine_date_and_time(remind_params[:start_at_date], remind_params[:start_at_time])
        shared_attrs = { title: remind_params[:title], start_at: start_at, group_id: remind_params[:group_id] }
        personal_attrs = remind_params.except(:title, :start_at_date, :start_at_time, :group_id)
        @remind.update!(shared_attrs.merge(personal_attrs).merge(start_at: start_at))

        # 同グループの他メンバーのコピーにも伝播
        Remind.where(group_id: @remind.group_id, creator_id: current_user.id)
              .where.not(id: @remind.id)
              .find_each do |copy|
          copy.update!(shared_attrs)
          RemindScheduler.clear(copy)
          RemindScheduler.schedule(copy)
        end
      elsif @remind.group_remind?
        # メンバー：個人項目のみ更新（件名・日時・グループは変更不可）
        personal_attrs = remind_params.except(:title, :start_at_date, :start_at_time, :group_id)
        start_at = combine_date_and_time(@remind.start_at.strftime("%Y/%m/%d"), @remind.start_at.strftime("%H:%M"))
        @remind.update!(personal_attrs.merge(start_at: start_at))
      else
        @remind.update!(remind_params.merge(
          start_at: combine_date_and_time(remind_params[:start_at_date], remind_params[:start_at_time])
        ))
      end
    end
    RemindScheduler.clear(@remind)
    RemindScheduler.schedule(@remind)
    flash.now[:notice] = t('.success')
  rescue ActiveRecord::RecordInvalid => e
    record_invalid_handler(e)
  end

  def destroy
    RemindScheduler.clear(@remind)
    @remind.destroy
    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.remove("remind_#{@remind.id}") }
      format.html { redirect_to root_path, notice: t('.success') }
    end
  end

  def copy
    new_remind = @remind.dup
    new_remind.title = "#{@remind.title}（コピー）"
    new_remind.recurrence_type = 'none'
    ActiveRecord::Base.transaction do
      new_remind.save!
      if @remind.reminder_time
        new_rt = @remind.reminder_time.dup
        new_rt.remind_id = new_remind.id
        new_rt.save!
      else
        new_remind.build_reminder_time.save!
      end
    end
    redirect_to edit_remind_path(new_remind), notice: t('.success')
  rescue ActiveRecord::RecordInvalid => e
    flash[:alert] = e.record.errors.full_messages.join(', ')
    redirect_to root_path
  end

  def calendar
    from = Date.parse(params[:from]) rescue Date.today
    to   = Date.parse(params[:to])   rescue from.end_of_month
    reminds = Remind.where(user_id: current_user.id)
    data = {}

    reminds.each do |remind|
      if remind.recurring?
        remind.occurrences_between(from, to).each do |occ|
          ds = occ.to_date.to_s
          data[ds] ||= []
          data[ds] << { id: remind.id, title: remind.title }
        end
      else
        next unless remind.start_at.to_date >= from && remind.start_at.to_date <= to
        ds = remind.start_at.to_date.to_s
        data[ds] ||= []
        data[ds] << { id: remind.id, title: remind.title }
      end
    end

    render json: data
  end

  def bulk_destroy_past
    past_reminds = Remind.where(user_id: current_user.id).where('start_at < ?', Time.zone.now).to_a
    count = past_reminds.size
    past_reminds.each { |r| RemindScheduler.clear(r) }
    Remind.where(id: past_reminds.map(&:id)).destroy_all
    redirect_to root_path, notice: t('.success', count: count)
  end

  private

  def record_invalid_handler(_e)
    render(action_name == "update" ? :edit : :new, status: :unprocessable_entity)
  end

  def set_remind
    @remind = Remind.find(params[:id])
  end

  def remind_params
    params.require(:remind).permit(
      :title, :memo, :start_at_date, :start_at_time, :snooze_flag, :snooze_time,
      :group_id, :recurrence_type, :recurrence_week_of_month,
      :recurrence_day_of_week, :recurrence_day_of_month, :recurrence_end_date,
      :recurrence_skip_holidays,
      recurrence_days_of_week: [],
      reminder_time_attributes: [
        :id, :at_start_flag, :one_min_before_flag, :three_min_before_flag, :five_min_before_flag,
        :ten_min_before_flag, :fifteen_min_before_flag, :thirty_min_before_flag,
        :one_hour_before_flag, :three_hour_before_flag, :one_day_before_flag
      ]
    )
  end

  def combine_date_and_time(date, time)
    Time.zone.parse("#{date} #{time}")
  end

  def apply_user_default_reminder_times(reminder_time)
    User::DEFAULT_REMINDER_FLAGS.each do |default_flag|
      flag = default_flag.to_s.delete_prefix('default_')
      reminder_time.send("#{flag}=", current_user.send(default_flag))
    end
  end
end

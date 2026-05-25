class GroupsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_group, only: [:edit, :update, :destroy]

  def index
    @groups = current_user.groups.includes(:users)
  end

  def new
    @group = Group.new
    @all_users = User.where.not(id: current_user.id).order(:name)
  end

  def create
    @group = Group.new(group_params.merge(owner_id: current_user.id))
    ActiveRecord::Base.transaction do
      @group.save!
      member_ids = (params[:group][:member_ids] || []).reject(&:blank?).map(&:to_i)
      member_ids << current_user.id
      @group.user_ids = member_ids.uniq
    end
    redirect_to groups_path, notice: t('.success')
  rescue ActiveRecord::RecordInvalid => e
    @all_users = User.where.not(id: current_user.id).order(:name)
    flash.now[:alert] = e.record.errors.full_messages.join(', ')
    render :new, status: :unprocessable_entity
  end

  def edit
    @all_users = User.where.not(id: current_user.id).order(:name)
  end

  def update
    ActiveRecord::Base.transaction do
      existing_member_ids = @group.user_ids
      @group.update!(group_params)
      member_ids = (params[:group][:member_ids] || []).reject(&:blank?).map(&:to_i)
      member_ids << current_user.id
      @group.user_ids = member_ids.uniq

      new_member_ids = @group.user_ids - existing_member_ids
      if new_member_ids.any?
        group_reminds = Remind.where(group_id: @group.id, user_id: existing_member_ids)
        new_member_ids.each do |new_user_id|
          group_reminds.each do |remind|
            next if Remind.exists?(group_id: @group.id, user_id: new_user_id, title: remind.title)
            new_remind = remind.dup
            new_remind.user_id = new_user_id
            new_remind.save!
            if remind.reminder_time
              new_rt = remind.reminder_time.dup
              new_rt.remind_id = new_remind.id
              new_rt.save!
            end
            RemindScheduler.schedule(new_remind)
          end
        end
      end
    end
    redirect_to groups_path, notice: t('.success')
  rescue ActiveRecord::RecordInvalid => e
    @all_users = User.where.not(id: current_user.id).order(:name)
    flash.now[:alert] = e.record.errors.full_messages.join(', ')
    render :edit, status: :unprocessable_entity
  end

  def destroy
    @group.destroy
    redirect_to groups_path, notice: t('.success')
  end

  private

  def set_group
    @group = current_user.groups.find(params[:id])
  end

  def group_params
    params.require(:group).permit(:name)
  end
end

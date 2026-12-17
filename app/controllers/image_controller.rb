class ImageController < ApplicationController
  include ProfilesHelper

  def destroy
    # only profile images can be deleted here, no other attachments like sharepics
    image = ActiveStorage::Attachment.find_by!(id: params[:id], record_type: 'Profile', name: 'image')
    profile = image.record

    unless can_edit_profile?(current_profile, profile)
      redirect_to profiles_url, notice: I18n.t('flash.profiles.no_permission')
      return
    end

    image.purge
    redirect_to profile_path(profile), notice: I18n.t('flash.image.destroyed')
  end
end

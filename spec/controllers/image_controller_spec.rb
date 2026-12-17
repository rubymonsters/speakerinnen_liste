# frozen_string_literal: true

RSpec.describe ImageController, type: :controller do
  include AuthHelper

  let!(:profile) { create(:published_profile) }
  let(:other_profile) { create(:published_profile) }
  let(:admin) { create(:profile, :admin) }

  before do
    profile.image.attach(io: File.open(Rails.root.join('spec/dummy.png')), filename: 'dummy.png', content_type: 'image/png')
  end

  describe 'DELETE #destroy' do
    it 'destroys the image of the own profile' do
      sign_in profile
      delete :destroy, params: { id: profile.image.id }
      expect(profile.reload.image.attached?).to be false
      expect(response).to redirect_to("/#{I18n.locale}/profiles/#{profile.slug}")
    end

    it 'lets an admin destroy the image of any profile' do
      sign_in admin
      delete :destroy, params: { id: profile.image.id }
      expect(profile.reload.image.attached?).to be false
    end

    it "does not destroy the image of other people's profile" do
      sign_in other_profile
      delete :destroy, params: { id: profile.image.id }
      expect(profile.reload.image.attached?).to be true
      expect(response).to redirect_to("/#{I18n.locale}/profiles")
    end

    it 'does not destroy the image when not signed in' do
      delete :destroy, params: { id: profile.image.id }
      expect(profile.reload.image.attached?).to be true
      expect(response).to redirect_to("/#{I18n.locale}/profiles")
    end

    it 'does not destroy attachments that are not profile images' do
      sharepic = create(:sharepic)
      sign_in admin
      expect do
        delete :destroy, params: { id: sharepic.image.id }
      end.to raise_error(ActiveRecord::RecordNotFound)
      expect(sharepic.reload.image.attached?).to be true
    end
  end
end

# frozen_string_literal: true

describe 'profile image upload' do
  let!(:ada) { create(:ada) }
  let(:too_big_image) do
    file = Tempfile.new(['too_big', '.png'])
    file.write('x' * (Profile::MAX_IMAGE_SIZE_MB.megabytes + 1))
    file.close
    file
  end

  before do
    sign_in ada
    visit edit_profile_path(ada, locale: :en)
  end

  it 'shows the same maximum file size in the hint and in the error message' do
    expect(page).to have_content("Maximum file size: #{Profile::MAX_IMAGE_SIZE_MB} MB")

    attach_file 'profile[image]', too_big_image.path
    click_on I18n.t(:update_button, scope: 'profiles.form', locale: :en)

    expect(page).to have_content("Only pictures up to #{Profile::MAX_IMAGE_SIZE_MB} MB are allowed")
    expect(page).to have_content(I18n.t(:image_not_saved, scope: 'profiles.form', locale: :en))
  end

  it 'lets the user upload another image after a failed upload' do
    attach_file 'profile[image]', too_big_image.path
    click_on I18n.t(:update_button, scope: 'profiles.form', locale: :en)

    attach_file 'profile[image]', Rails.root.join('spec/dummy.png')
    click_on I18n.t(:update_button, scope: 'profiles.form', locale: :en)

    expect(page).to have_content(I18n.t('flash.profiles.saved', locale: :en))
    expect(ada.reload.image).to be_attached
  end

  context 'with a stored image' do
    before do
      ada.image.attach(io: File.open(Rails.root.join('spec/dummy.png')), filename: 'dummy.png', content_type: 'image/png')
      visit edit_profile_path(ada, locale: :en)
    end

    it 'keeps showing the stored image with its delete link after a failed upload' do
      attach_file 'profile[image]', too_big_image.path
      click_on I18n.t(:update_button, scope: 'profiles.form', locale: :en)

      expect(page).to have_content(I18n.t(:image_not_saved_kept_old, scope: 'profiles.form', locale: :en))
      expect(page).to have_css('img.img-thumbnail')
      expect(page).to have_link('Delete my photo')
      expect(ada.reload.image.filename.to_s).to eq('dummy.png')
    end
  end
end

# frozen_string_literal: true

describe 'profile', type: :model do
  let!(:profile) { FactoryBot.create(:profile) }
  let!(:profile2) { FactoryBot.create(:ada) }
  let!(:profile3) { FactoryBot.create(:laura) }

  describe 'profile settings' do
    it 'has a valid factory' do
      expect(FactoryBot.build(:profile)).to be_valid
    end

    it "by default isn't admin" do
      expect(profile.admin).to be(false)
    end

    it 'admin is true when user is admin' do
      profile_admin = FactoryBot.build(:profile, admin: true)
      expect(profile_admin.admin).to be(true)
    end

    it 'returns a profile fullname as a string' do
      expect(profile.fullname).to eq 'Susi Sonnenschein'
    end

    it 'is invalid without email' do
      profile_no_email = FactoryBot.build(:profile, email: nil)
      profile_no_email.valid?
      expect(profile_no_email.errors[:email].size).to eq(1)
    end

    it 'is invalid when email address is already taken' do
      first_profile_same_email = FactoryBot.create(:profile)
      email = first_profile_same_email.email
      second_profile_same_email = FactoryBot.build(:profile, email: email)
      second_profile_same_email.valid?
      expect(second_profile_same_email.errors[:email].size).to eq(1)
    end
  end

describe 'admin_search' do
  context 'admin searches for profile by email address' do
    let!(:profile) { create(:profile, email: 'anna.meier@example.org') }

    it 'searches for email address' do
      expect(Profile.admin_search("anna.meier@example.org")).to eq [profile]
    end
  end
end

  describe '#name_or_email' do
    context 'user has no name information only email adress' do
      let(:profile) { create(:profile, firstname: nil, lastname: nil, email: 'factorygirl@test.de') }

      it 'return the email adress' do
        expect(profile.name_or_email).to eq 'factorygirl@test.de'
      end
    end

    context 'user has name information' do
      it 'return the fullname' do
        expect(profile.name_or_email).to eq 'Susi Sonnenschein'
      end
    end

    context 'delete trailing white space' do
      let(:profile) { create(:profile, firstname: 'Ada ', lastname: 'Lovelace ', email: 'factorygirl@test.de') }

      it 'in firstname and lastname' do
        expect(profile.firstname).to eq 'Ada'
        expect(profile.lastname).to eq 'Lovelace'
      end
    end
  end

  describe 'iso_languages' do
    it 'is empty' do
      expect(Profile.new.iso_languages).to eq []
    end

    it 'saves to iso_languages without the empty string in the array' do
      profile = FactoryBot.build(:profile, iso_languages: ['en', 'es', ''])
      profile.save!
      profile.reload
      expect(profile.iso_languages).to eq %w[en es]
    end

    context 'language string only valid when correct format' do
      it 'is valid for single language' do
        profile = Profile.new(iso_languages: ['en'])
        profile.valid?
        expect(profile.errors[:iso_languages].size).to eq(0)
      end

      it 'empty strings are ignored in the validation' do
        # we need them because of empty checkbox array handling Gotcha
        # see: http://api.rubyonrails.org/classes/ActionView/Helpers/FormHelper.html#method-i-check_box
        profile = Profile.new(iso_languages: ['en', ''])
        profile.valid?
        expect(profile.errors[:iso_languages].size).to eq(0)
      end

      it 'is valid for two languages' do
        profile = Profile.new(iso_languages: %w[en de])
        profile.valid?
        expect(profile.errors[:iso_languages].size).to eq(0)
      end
    end
  end

  describe 'profile tag filter' do
    let!(:ruby_expert) { create(:published_profile, topic_list: %w[ruby algorithms]) }
    let!(:java_expert) { create(:published_profile, topic_list: %w[java]) }
    let!(:c_expert) { create(:published_profile, topic_list: %w[c]) }

    it 'only shows the profile which is tagged' do
      expect(Profile.has_tags("ruby").first).to eq ruby_expert
      expect(Profile.has_tags("ruby").count).to eq 1
      expect(Profile.has_tags("ruby, java").count).to eq 2
    end
  end

  describe 'cities' do
    it 'gets rid of additional charaters' do
      profile.city_de = 'Rom & Wien'
      profile.city_en = 'Rom or Paris'
      profile.save!
      expect(profile.cities).to eq(%w[Rom Wien Paris])
    end
  end

  describe 'profession' do
    it 'returns a profession' do
      expect(profile2.profession).to eq("computer scientist")
    end

    it 'forces 80 character limit for a profession' do
      profile = Profile.new(profession: 'a' * 61)
      profile.valid?
      expect(profile.errors[:profession].size).to eq(1)
    end
  end

  describe 'length of fields limited in the database' do
    it 'is invalid with a website longer than 255 characters' do
      profile = Profile.new(website_de: "https://example.com/#{'a' * 236}")
      profile.valid?
      expect(profile.errors[:website_de].size).to eq(1)
    end

    it 'is invalid with an additional website longer than 255 characters' do
      profile = Profile.new(website_2_de: "https://example.com/#{'a' * 236}", website_3_en: "https://example.com/#{'a' * 236}")
      profile.valid?
      expect(profile.errors[:website_2_de].size).to eq(1)
      expect(profile.errors[:website_3_en].size).to eq(1)
    end

    it 'only reports the locale that is too long' do
      profile = Profile.new(website_en: "https://example.com/#{'a' * 236}")
      profile.valid?
      expect(profile.errors[:website_en].size).to eq(1)
      expect(profile.errors[:website_de]).to be_empty
    end

    it 'keeps the saved slug in the url when a changed name is too long' do
      profile = create(:published_profile, firstname: 'Ada', lastname: 'Lovelace')
      saved_slug = profile.slug
      profile.lastname = 'a' * 256
      expect(profile.save).to be false
      expect(profile.to_param).to eq(saved_slug)
    end

    it 'is valid with a website of 255 characters' do
      profile = Profile.new(website_de: "https://example.com/#{'a' * 235}")
      profile.valid?
      expect(profile.errors[:website_de]).to be_empty
    end
  end

  describe 'scopes' do
    it 'returns only published profiles' do
      profile.update(published: false)
      profile2.update(published: true)
      profile3.update(published: true)
      expect(Profile.is_published).to match_array [profile2, profile3]
    end

    it 'returns only profile that were not exported' do
      profile.update(exported_at: Time.current)
      profile2.update(exported_at: nil)
      profile3.update(exported_at: nil)
      expect(Profile.not_exported).to match_array [profile2, profile3]
    end
  end

  describe 'by_region' do
    before do
      create(:published_profile, country: 'AT', state: 'vorarlberg')
      create(:published_profile, country: 'AT', state: 'vorarlberg')
      create(:published_profile, country: 'AT', state: 'upper-austria')
      create(:published_profile, country: 'DE', state: 'berlin')
      create(:published_profile, state: nil)
    end

    it { expect(Profile.by_region('AT').count).to eq 5 }
    it { expect(Profile.by_region('DE').count).to eq 1 }
    it { expect(Profile.by_region(:'vorarlberg').count).to eq 3 }
    it { expect(Profile.by_region(:ooe).count).to eq 1 }
    it { expect(Profile.by_region('berlin').count).to eq 1 }
    it { expect(Profile.by_region('hamburg').count).to eq 0 }
    it { expect(Profile.by_region(nil).count).to eq 8 }
  end

  describe 'search' do
    it 'returns a profile by firstname' do
      expect(Profile.search('Ada').count).to eq 1
    end

    it 'returns a profile by lastname' do
      expect(Profile.search('Lovelace').count).to eq 1
    end

    it 'returns a profile by fullname' do
      expect(Profile.search('Ada Lovelace').count).to eq 1
    end

    it 'returns a profile by bio_de' do
      expect(Profile.search('Algorithmus').count).to eq 1
    end

    it 'returns a profile by bio_en' do
      expect(Profile.search('algorithm').count).to eq 1
    end

    it 'returns a profile by main_topic_de' do
      expect(Profile.search('Mathematik Genie').count).to eq 1
    end

    it 'returns a profile by main_topic_en' do
      expect(Profile.search('math wiz').count).to eq 1
    end

    it 'returns a profile by city_en' do
      expect(Profile.search('London').count).to eq 1
    end

    it 'returns a profile by state' do
      expect(Profile.search('carinthia').count).to eq 1
    end

    it 'returns partial matches of a word' do
      expect(Profile.search('Love').count).to eq 1
    end
  end

  describe 'search vector maintenance' do
    it 'is refreshed when a translated attribute changes' do
      profile2.update!(main_topic_de: 'Lochkarten')

      expect(Profile.search('Lochkarten')).to eq [profile2]
      expect(Profile.search('Mathematik')).to be_empty
    end

    it 'is refreshed when topics are added' do
      profile2.update!(topic_list: 'Rechenmaschine')

      expect(Profile.search('Rechenmaschine')).to eq [profile2]
    end

    it 'is refreshed for every tagged profile when a tag is renamed' do
      profile2.update!(topic_list: 'Rechenmaschine')
      ActsAsTaggableOn::Tag.find_by(name: 'rechenmaschine').update!(name: 'analytical engine')

      expect(Profile.search('Rechenmaschine')).to be_empty
      expect(Profile.search('analytical engine')).to eq [profile2]
    end
  end

  describe 'facet filters' do
    describe '.by_state' do
      it 'matches the state exactly rather than by word' do
        saxony = FactoryBot.create(:published_profile, state: 'saxony')
        FactoryBot.create(:published_profile, state: 'lower-saxony')
        FactoryBot.create(:published_profile, state: 'saxony-anhalt')

        expect(Profile.by_state('saxony')).to eq [saxony]
      end
    end

    describe '.by_city' do
      it 'finds cities listed alongside others without surrounding spaces' do
        combined = FactoryBot.create(:published_profile, city_de: 'Köln/Berlin')
        spaced = FactoryBot.create(:published_profile, city_de: 'Berlin, Potsdam')
        FactoryBot.create(:published_profile, city_de: 'Berlingen')

        expect(Profile.by_city('Berlin')).to contain_exactly(combined, spaced)
      end

      it 'treats regexp metacharacters in the filter as literal text' do
        expect(Profile.by_city('Berlin.*')).to be_empty
      end
    end

    describe '.by_language' do
      it 'matches a whole iso code in the serialised list' do
        polish = FactoryBot.create(:published_profile, iso_languages: %w[de pl])
        FactoryBot.create(:published_profile, iso_languages: %w[de en])

        expect(Profile.by_language('pl')).to eq [polish]
      end
    end
  end

  describe '.typeahead' do
    it 'suggests a topic only once when it differs in surrounding spaces' do
      FactoryBot.create(:published_profile, topic_list: ['social media'])
      FactoryBot.create(:published_profile, main_topic_de: 'social media ')
      FactoryBot.create(:published_profile, main_topic_de: ' Social Media')

      expect(Profile.typeahead('social media')).to eq ['social media']
    end
  end

  describe 'image validation' do
    let(:big_image) { StringIO.new('x' * (Profile::MAX_IMAGE_SIZE_MB.megabytes + 1)) }

    it 'rejects new uploads bigger than the maximum size' do
      profile.image.attach(io: big_image, filename: 'big.png', content_type: 'image/png')
      expect(profile).not_to be_valid
      expect(profile.errors.full_messages).to include(
        I18n.t('errors.messages.file_size_too_big', max_size: Profile::MAX_IMAGE_SIZE_MB)
      )
    end

    it 'does not block saving the profile when an already stored image is too big' do
      profile.image.attach(io: StringIO.new('x'), filename: 'small.png', content_type: 'image/png')
      profile.image.blob.update_column(:byte_size, Profile::MAX_IMAGE_SIZE_MB.megabytes + 1)
      expect(profile.reload.update(firstname: 'Grace')).to be(true)
    end

    it 'keeps the stored image after discarding a rejected upload' do
      profile.image.attach(io: File.open(Rails.root.join('spec/dummy.png')), filename: 'dummy.png', content_type: 'image/png')
      profile.update(image: Rack::Test::UploadedFile.new(big_image, 'image/png', original_filename: 'big.png'))
      profile.discard_unsaved_image
      expect(profile.image.filename.to_s).to eq('dummy.png')
      expect(profile.stored_image?).to be(true)
    end
  end
end

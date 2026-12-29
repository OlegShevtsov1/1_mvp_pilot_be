RSpec.describe Task, type: :model do
  subject { build(:task) }

  describe 'associations' do
    it { is_expected.to belong_to(:project).counter_cache(true) }
  end

  describe 'validations' do
    subject { described_class.new(name: "Test", description: "Test", status: nil) }

    let(:valid_statuses) { %w[not_started in_progress completed] }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:description) }
    it { is_expected.to validate_presence_of(:status) }

    it 'validates that status is included in the allowed values' do
      valid_statuses.each do |valid_status|
        expect(build(:task, status: valid_status)).to be_valid
      end
    end

    context 'when status is not included in the allowed values' do
      it 'validates task' do
        subject.valid?

        expect(subject.errors[:status]).to include("can't be blank")
      end
    end

    subject { build(:task, status: nil) }

    it "validates presence of status" do
      subject.valid?

      expect(subject.errors[:status]).to include("can't be blank")
    end

    it 'starts a task as not started when no status is given' do
      expect(described_class.new(name: 'Test', description: 'Test').status).to eq('not_started')
    end

    it 'rejects a status outside the three and names the allowed ones' do
      task = build(:task, status: 'archived')

      expect(task).not_to be_valid
      expect(task.errors[:status]).to include('must be one of: not_started, in_progress, completed')
    end
  end

  describe 'enums' do
    let(:expected_statuses) do {
      "not_started" => "not_started",
      "in_progress" => "in_progress",
      "completed" => "completed"
    } end

    it 'defines status as a string-based enum with correct values' do
      expect(described_class.statuses).to eq(expected_statuses)
    end
  end

  describe 'creation order' do
    let(:project) { create(:project) }
    let(:t0) { Time.zone.parse('2026-01-01 10:00:00') }

    def in_scope = project.tasks.in_creation_order.to_a
    def sorted(*tasks) = described_class.sort_in_creation_order(tasks)

    context 'when tasks were created at distinct times' do
      let!(:newest) { create(:task, project: project, created_at: t0 + 2.minutes) }
      let!(:oldest) { create(:task, project: project, created_at: t0) }
      let!(:middle) { create(:task, project: project, created_at: t0 + 1.minute) }

      it 'serves them oldest first from the scope and from the sort helper' do
        expect(in_scope).to eq([ oldest, middle, newest ])
        expect(sorted(middle, newest, oldest)).to eq([ oldest, middle, newest ])
      end

      it 'keeps the position of a task after its status, name or description is edited' do
        oldest.update!(status: 'completed')
        middle.update!(name: 'Renamed task', description: 'A new description of the task')

        expect(in_scope).to eq([ oldest, middle, newest ])
        expect(sorted(*[ newest, middle, oldest ].map(&:reload))).to eq([ oldest, middle, newest ])
      end
    end

    context 'when two tasks were created at the same moment' do
      let!(:later) { create(:task, project: project, created_at: t0 + 1.minute) }
      let!(:tie_low) { create(:task, project: project, created_at: t0) }
      let!(:tie_high) { create(:task, project: project, created_at: t0) }
      let!(:earlier) { create(:task, project: project, created_at: t0 - 1.minute) }

      before { tie_low.update!(name: 'Edited tied task') }

      it 'serves them in the order they were recorded, between the earlier and the later tasks' do
        expect(in_scope).to eq([ earlier, tie_low, tie_high, later ])
        expect(sorted(later, tie_high, tie_low, earlier)).to eq([ earlier, tie_low, tie_high, later ])
      end
    end
  end
end

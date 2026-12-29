require 'swagger_helper'
require 'schemas/projects'

RSpec.describe 'API V1 Projects', type: :request do
  let(:user) { create(:user) }

  shared_examples 'an unauthorized request' do
    let(:Authorization) { 'Bearer invalid' }

    run_test! do
      expect(json_response).to eq('error' => 'Not Authorized')
    end
  end

  shared_examples 'a not found request' do
    run_test! do
      expect(json_response).to eq('error' => 'Not Found')
    end
  end

  path '/api/v1/projects' do
    get 'Lists all projects for user' do
      description "#{Schemas::Tasks::CREATION_ORDER_DESCRIPTION} This holds for the tasks inside every project, " \
                  'with and without `task_status`. The order of projects is unchanged.'
      tags 'Projects'
      consumes 'application/json'
      produces 'application/json'
      auth_security
      parameter name: :task_status, in: :query, required: false,
                schema: { type: :string, enum: Task::STATUSES }

      let!(:completed_project) { create(:project, user: user) }
      let!(:not_started_project) { create(:project, user: user) }

      before do
        create(:task, :completed, project: completed_project)
        create(:task, project: not_started_project)
        create(:task, :completed, project: create(:project))
      end

      response '200', 'projects found' do
        schema schema_data_obj(Schemas::Projects::PROJECTS_COLLECTION_SCHEMA)
        authenticate_with_bearer

        context 'without a task status filter' do
          run_test_with_example! do
            data = json_response['data']
            expect(data.pluck('id')).to contain_exactly(completed_project.id, not_started_project.id)
            expect(data.to_h { |project| [ project['id'], project['tasks'].pluck('status') ] })
              .to eq(completed_project.id => %w[completed], not_started_project.id => %w[not_started])
          end
        end

        context 'with a task status filter' do
          let(:task_status) { 'completed' }

          run_test! do
            expect(json_response['data'].pluck('id')).to eq([ completed_project.id ])
          end
        end
      end

      response '401', 'unauthorized' do
        it_behaves_like 'an unauthorized request'
      end
    end

    post 'Creates a project' do
      tags 'Projects'
      consumes 'application/json'
      produces 'application/json'
      auth_security
      parameter name: :project, in: :body, schema: Schemas::Projects::PROJECT_REQUEST_SCHEMA

      let(:project) { { project: { name: 'Test Project', description: 'This is a test description with at least 20 characters' } } }

      response '201', 'project created' do
        schema schema_data_obj(Schemas::Projects::PROJECT_RESPONSE_SCHEMA)
        authenticate_with_bearer

        run_test_with_example! do
          expect(json_response.dig('data', 'name')).to eq('Test Project')
          expect(Project.find(json_response.dig('data', 'id')).user_id).to eq(user.id)
        end
      end

      response '401', 'unauthorized' do
        it_behaves_like 'an unauthorized request'
      end

      response '422', 'invalid request' do
        authenticate_with_bearer
        let!(:project_count_before) { Project.count }

        context 'with a name shorter than 5 characters' do
          let(:project) { { project: { name: 'abcd', description: 'x' * 30 } } }

          run_test! do
            expect(json_response['errors']).to include('Name is too short (minimum is 5 characters)')
            expect(Project.count).to eq(project_count_before)
          end
        end

        context 'with a description longer than 120 characters' do
          let(:project) { { project: { name: 'Test Project', description: 'x' * 121 } } }

          run_test! do
            expect(json_response['errors']).to include('Description is too long (maximum is 120 characters)')
            expect(Project.count).to eq(project_count_before)
          end
        end
      end
    end
  end

  path '/api/v1/projects/{id}' do
    parameter name: 'id', in: :path, type: :integer, required: true

    let(:existing_project) { create(:project, user: user) }
    let(:id) { existing_project.id }

    get 'Retrieves a project' do
      description Schemas::Tasks::CREATION_ORDER_DESCRIPTION
      tags 'Projects'
      consumes 'application/json'
      produces 'application/json'
      auth_security

      response '200', 'project found' do
        schema schema_data_obj(Schemas::Projects::PROJECT_RESPONSE_SCHEMA)
        authenticate_with_bearer

        run_test_with_example!
      end

      response '401', 'unauthorized' do
        it_behaves_like 'an unauthorized request'
      end

      response '404', 'project not found' do
        authenticate_with_bearer

        context 'when the project does not exist' do
          let(:id) { 999999 }

          it_behaves_like 'a not found request'
        end

        context "when the project is another user's" do
          let(:id) { create(:project).id }

          it_behaves_like 'a not found request'
        end
      end
    end

    put 'Updates a project' do
      tags 'Projects'
      consumes 'application/json'
      produces 'application/json'
      auth_security
      parameter name: :project, in: :body, schema: Schemas::Projects::PROJECT_REQUEST_SCHEMA

      let(:project) { { project: { name: 'Updated Project' } } }

      response '200', 'project updated' do
        schema schema_data_obj(Schemas::Projects::PROJECT_RESPONSE_SCHEMA)
        authenticate_with_bearer

        run_test_with_example! do
          expect(json_response.dig('data', 'name')).to eq('Updated Project')
          expect(existing_project.reload.name).to eq('Updated Project')
        end
      end

      response '401', 'unauthorized' do
        it_behaves_like 'an unauthorized request'
      end

      response '404', 'project not found' do
        authenticate_with_bearer
        let(:id) { 999999 }

        it_behaves_like 'a not found request'
      end

      response '422', 'invalid request' do
        authenticate_with_bearer
        let(:project) { { project: { name: 'x' * 21 } } }

        run_test! do
          expect(json_response['errors']).to include('Name is too long (maximum is 20 characters)')
          expect(existing_project.reload.name).not_to eq('x' * 21)
        end
      end
    end

    delete 'Deletes a project' do
      tags 'Projects'
      consumes 'application/json'
      produces 'application/json'
      auth_security

      response '204', 'project deleted' do
        authenticate_with_bearer

        run_test! do
          expect(Project.exists?(existing_project.id)).to be(false)
        end
      end

      response '401', 'unauthorized' do
        it_behaves_like 'an unauthorized request'
      end

      response '404', 'project not found' do
        authenticate_with_bearer
        let(:id) { 999999 }

        it_behaves_like 'a not found request'
      end

      response '422', 'project still has tasks' do
        authenticate_with_bearer
        let!(:task) { create(:task, project: existing_project) }

        run_test! do
          expect(json_response['errors']).to eq([ 'Cannot delete record because dependent tasks exist' ])
          expect(Project.exists?(existing_project.id)).to be(true)
          expect(Task.exists?(task.id)).to be(true)
        end
      end
    end
  end

  describe 'task order inside projects (t678)' do
    let(:headers) { { 'Authorization' => "Bearer #{create(:oauth_access_token, resource_owner_id: user.id).plaintext_token}" } }
    let(:t0) { Time.zone.parse('2026-01-01 10:00:00') }

    # Inserted newest first and edited afterwards, so neither insert order nor update order is creation order.
    def edited_project_tasks(project, status: 'not_started')
      newest = create(:task, project: project, status: status, created_at: t0 + 2.minutes)
      oldest = create(:task, project: project, status: status, created_at: t0)
      middle = create(:task, project: project, status: status, created_at: t0 + 1.minute)
      oldest.update!(status: 'completed')
      middle.update!(name: 'Renamed task', description: 'A new description of the task')
      [ oldest.id, middle.id, newest.id ]
    end

    def body_of(path)
      get path, headers: headers
      expect(response).to have_http_status(:ok)
      json_response['data']
    end

    def task_ids_by_project(path)
      body_of(path).to_h { |project| [ project['id'], project['tasks'].pluck('id') ] }
    end

    it 'shows the edited tasks of a single project oldest first, as its task list does' do
      project = create(:project, user: user)
      creation_order = edited_project_tasks(project)

      expect(body_of("/api/v1/projects/#{project.id}")['tasks'].pluck('id')).to eq(creation_order)
      expect(body_of("/api/v1/projects/#{project.id}/tasks").pluck('id')).to eq(creation_order)
    end

    it 'shows every project\'s tasks oldest first in the project list, also on a cached read' do
      first_project = create(:project, user: user)
      second_project = create(:project, user: user)
      expected = {
        first_project.id => edited_project_tasks(first_project),
        second_project.id => edited_project_tasks(second_project)
      }

      expect(task_ids_by_project('/api/v1/projects')).to eq(expected)
      expect(task_ids_by_project('/api/v1/projects')).to eq(expected)
    end

    it 'shows only the matching tasks, oldest first, in the project list filtered by a task status' do
      mixed_project = create(:project, user: user)
      newest = create(:task, :completed, project: mixed_project, created_at: t0 + 3.minutes)
      create(:task, project: mixed_project, created_at: t0)
      middle = create(:task, :completed, project: mixed_project, created_at: t0 + 1.minute)
      create(:task, :in_progress, project: mixed_project, created_at: t0 + 2.minutes)
      middle.update!(name: 'Renamed task', description: 'A new description of the task')
      create(:task, project: create(:project, user: user))

      expect(task_ids_by_project('/api/v1/projects?task_status=completed')).to eq(mixed_project.id => [ middle.id, newest.id ])
    end
  end
end

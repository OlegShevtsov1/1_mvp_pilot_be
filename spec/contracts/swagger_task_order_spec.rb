require 'rails_helper'
require 'json'

# The published contract promises creation order for a project's tasks (ADR-0003). Read as text, like
# spec/deploy/swagger_smoke_coverage_spec.rb, so it checks the committed document rather than the rswag run.
RSpec.describe 'Creation order of tasks in swagger/v1/swagger.json' do
  let(:document) { JSON.parse(Rails.root.join('swagger/v1/swagger.json').read) }
  let(:promise) { 'Tasks come in creation order, from the oldest to the newest' }
  let(:project_fields) { %w[id name description user_id created_at updated_at tasks] }
  let(:task_fields) { %w[id name description status project_id] }

  def list_operation(path) = document.dig('paths', path, 'get')
  def response_schema(path) = list_operation(path).dig('responses', '200', 'content', 'application/json', 'schema')
  def data_schema(path) = response_schema(path).dig('properties', 'data')

  {
    '/api/v1/projects' => %w[properties data items],
    '/api/v1/projects/{id}' => %w[properties data]
  }.each do |path, to_project|
    it "states the order of the tasks inside a project on GET #{path}, with the same fields" do
      project = response_schema(path).dig(*to_project)

      expect(list_operation(path)['description']).to include(promise)
      expect(project['properties'].keys).to eq(project_fields)
      expect(project.dig('properties', 'tasks', 'description')).to include(promise)
      expect(project.dig('properties', 'tasks', 'items', 'properties').keys).to eq(task_fields)
    end
  end

  it 'states the order of the task list on GET /api/v1/projects/{project_id}/tasks, with the same fields' do
    path = '/api/v1/projects/{project_id}/tasks'

    expect(list_operation(path)['description']).to include(promise)
    expect(data_schema(path)['description']).to include(promise)
    expect(data_schema(path).dig('items', 'properties').keys).to eq(task_fields)
  end
end

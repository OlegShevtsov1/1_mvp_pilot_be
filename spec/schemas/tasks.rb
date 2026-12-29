module Schemas
  module Tasks
    CREATION_ORDER_DESCRIPTION = 'Tasks come in creation order, from the oldest to the newest; ' \
                                 'tasks created at the same moment keep the order in which they were recorded.'

    TASK_SCHEMA = {
      type: :object,
      properties: {
        id: { type: :integer },
        name: { type: :string },
        description: { type: :string },
        status: { type: :string, enum: Task::STATUSES },
        project_id: { type: :integer }
      },
      required: %w[id name description status]
    }.freeze

    TASK_REQUEST_SCHEMA = {
      type: :object,
      properties: {
        task: {
          type: :object,
          properties: {
            name: { type: :string },
            description: { type: :string },
            status: { type: :string, enum: Task::STATUSES }
          }
        }
      },
      required: %w[task]
    }.freeze

    TASK_RESPONSE_SCHEMA = TASK_SCHEMA

    TASKS_COLLECTION_SCHEMA = {
      type: :array,
      description: CREATION_ORDER_DESCRIPTION,
      items: TASK_SCHEMA
    }.freeze
  end
end

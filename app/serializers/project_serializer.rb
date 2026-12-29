class ProjectSerializer < BaseSerializer
  attributes :id, :name, :description

  # Plain hashes, not belongs_to/has_many: a serializer per task made the dashboard list of 50 projects and 500 tasks
  # take ~1 s (PILOT-414). The fields come from UserSerializer and TaskSerializer, so the nested objects keep their
  # fields (associations excluded, as before).
  attribute(:user) { UserSerializer._attributes.index_with { |key| object.user.read_attribute_for_serialization(key) } }
  # Sorted here, not by an ordered has_many: the task_status list eager-loads tasks through a join, which drops an
  # association's order (ADR-0001).
  attribute(:tasks) do
    Task.sort_in_creation_order(object.tasks).map do |task|
      TaskSerializer._attributes.index_with { |key| task.read_attribute_for_serialization(key) }
    end
  end
end

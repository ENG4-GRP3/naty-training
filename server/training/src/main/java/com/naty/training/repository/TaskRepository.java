package com.naty.training.repository;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.naty.training.models.Task;

@Repository
public interface TaskRepository extends JpaRepository<Task, UUID> {

    List<Task> findByBusinessId(UUID businessId);

    /** Tasks assigned to any of these queues, for syncing a person who joined or left one. */
    List<Task> findByAssigneeTypeAndAssigneeDepartmentIdIn(String assigneeType, Collection<UUID> departmentIds);

    /** Tasks assigned directly to this person. */
    List<Task> findByAssigneePersonId(UUID personId);

    /** How many tasks are assigned to this queue, whatever their status. */
    long countByAssigneeDepartmentId(UUID departmentId);

    /**
     * Tasks whose queue tags contain this text anywhere, even inside a longer name, so
     * the caller still has to compare tag by tag.
     */
    List<Task> findByDepartmentContainingIgnoreCase(String text);

}

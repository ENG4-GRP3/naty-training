package com.naty.training.repository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.naty.training.models.TaskAssignment;

@Repository
public interface TaskAssignmentRepository extends JpaRepository<TaskAssignment, UUID> {

    List<TaskAssignment> findByTaskId(UUID taskId);

    List<TaskAssignment> findByPersonId(UUID personId);

    Optional<TaskAssignment> findByTaskIdAndPersonId(UUID taskId, UUID personId);

    /** Whether anyone has answered the task's quiz yet, which locks it. */
    boolean existsByTaskIdAndAttemptsGreaterThan(UUID taskId, int attempts);

    /** {@code [taskId, status, count]} rows, for the progress shown on each card. */
    @Query("SELECT a.taskId, a.status, COUNT(a) FROM TaskAssignment a WHERE a.taskId IN :taskIds "
            + "GROUP BY a.taskId, a.status")
    List<Object[]> countByTaskIdsAndStatus(@Param("taskIds") Collection<UUID> taskIds);

    @Query("SELECT a.taskId FROM TaskAssignment a WHERE a.personId = :personId")
    List<UUID> findTaskIdsByPersonId(@Param("personId") UUID personId);
}

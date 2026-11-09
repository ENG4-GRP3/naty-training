package com.naty.training.repository;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.naty.training.models.QuizQuestion;

@Repository
public interface QuizQuestionRepository extends JpaRepository<QuizQuestion, UUID> {

    List<QuizQuestion> findByTaskIdOrderBySortOrderAsc(UUID taskId);

    boolean existsByTaskId(UUID taskId);

    /** {@code [taskId, count]} rows, one per task that has a quiz. */
    @Query("SELECT q.taskId, COUNT(q) FROM QuizQuestion q WHERE q.taskId IN :taskIds GROUP BY q.taskId")
    List<Object[]> countByTaskIds(@Param("taskIds") Collection<UUID> taskIds);

    /** Removes a task's quiz; its options go with it (ON DELETE CASCADE). */
    @Modifying(flushAutomatically = true, clearAutomatically = true)
    @Query("DELETE FROM QuizQuestion q WHERE q.taskId = :taskId")
    void deleteByTaskId(@Param("taskId") UUID taskId);
}

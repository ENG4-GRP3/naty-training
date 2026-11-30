package com.naty.training.services;

import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.naty.training.exception.ForbiddenException;
import com.naty.training.models.Task;
import com.naty.training.models.Users;
import com.naty.training.repository.TaskAssignmentRepository;
import com.naty.training.security.Roles;

/**
 * Which tasks the caller may reach. ADMIN and SUPERVISOR reach every task; anyone else
 * reaches only their own (see {@link #isOwn}).
 */
@Service
public class TaskAccessService {

    @Autowired
    private CurrentUserService currentUser;

    @Autowired
    private TaskAssignmentRepository assignmentRepository;

    /** Those of [tasks] the caller may see. */
    public List<Task> visible(List<Task> tasks) {
        Users account = currentUser.account();
        if (Roles.isPrivileged(account.getRoles())) {
            return tasks;
        }
        Set<UUID> assigned = assignedTaskIds(account);
        return tasks.stream()
                .filter(task -> isOwn(task, account.getUsername(), assigned))
                .toList();
    }

    /** A 403 unless the caller may see and change [task]. */
    public void requireAccess(Task task) {
        Users account = currentUser.account();
        if (Roles.isPrivileged(account.getRoles())) {
            return;
        }
        if (!isOwn(task, account.getUsername(), assignedTaskIds(account))) {
            throw new ForbiddenException("Você só tem acesso às suas próprias tarefas.");
        }
    }

    /**
     * Whether [task] is the common user's own: it reaches them (directly or through a
     * queue), or they are its responsible. {@code responsible} is free text, so that
     * part is a match on the login name.
     */
    static boolean isOwn(Task task, String username, Set<UUID> assignedTaskIds) {
        return (username != null && username.equals(task.getResponsible()))
                || assignedTaskIds.contains(task.getId());
    }

    private Set<UUID> assignedTaskIds(Users account) {
        return new HashSet<>(assignmentRepository.findTaskIdsByPersonId(account.getId_person()));
    }
}

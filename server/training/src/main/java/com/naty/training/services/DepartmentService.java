package com.naty.training.services;

import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.naty.training.exception.BusinessException;
import com.naty.training.exception.ConflictException;
import com.naty.training.exception.DepartmentNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import com.naty.training.models.Department;
import com.naty.training.models.Task;
import com.naty.training.repository.DepartmentRepository;
import com.naty.training.repository.TaskRepository;

/**
 * The queues ("filas"). Anyone signed in reads them, to pick from; only an ADMIN
 * creates, renames or deletes one.
 *
 * <p>People and assigned tasks point at a queue by id, but a task is also tagged with
 * queue names, as text in {@code task.department}. So a name has to be unique and fit
 * that format, and renaming a queue rewrites the tags that carry its old name.
 */
@Service
public class DepartmentService {

    /** {@code department.name}. */
    static final int MAX_NAME_LENGTH = 100;

    /** {@code task.department}, which holds every tag of a task. */
    static final int MAX_TAGS_LENGTH = 255;

    /** Between the names in {@code task.department}; the clients split on it too. */
    private static final String TAG_SEPARATOR = ",";

    private static final String DEFAULT_SITUATION = "pendente";

    @Autowired
    private DepartmentRepository repository;

    @Autowired
    private TaskRepository taskRepository;

    @Autowired
    private CurrentUserService currentUser;

    private Logger logger = Logger.getLogger(DepartmentService.class.getName());

    GlobalExceptionHandler globalExceptionHandler = new GlobalExceptionHandler();

    public List<Department> findAll() {
        logger.info("Retornando todas as filas");

        return repository.findAll();
    }

    public Department findById(UUID id) {
        logger.info("Pesquisando uma fila");
        return repository.findById(id)
                .orElseThrow(() -> new DepartmentNotFoundException(id));
    }

    /** {@code POST /department}. ADMIN only. */
    @Transactional
    public Department createRow(Department departament) {
        currentUser.requireAdmin();

        String name = validName(departament.getName());
        if (repository.existsByNameIgnoreCase(name)) {
            throw duplicate(name);
        }

        logger.info("Criando uma fila");

        // An id in the request would save over the queue that already has it
        departament.setId(null);
        departament.setName(name);

        // situation is NOT NULL in the database, and the clients only send a name
        if (departament.getSituation() == null) {
            departament.setSituation(DEFAULT_SITUATION);
        }

        return repository.save(departament);
    }

    /**
     * {@code PUT /department/{id}}: changes only what the request sends. A new name
     * also replaces the old one in the tags of every task. ADMIN only.
     */
    @Transactional
    public Department updateRow(UUID id, Department updateData) {
        currentUser.requireAdmin();
        logger.info("Atualizando uma fila");

        var entity = repository.findById(id)
                .orElseThrow(() -> new DepartmentNotFoundException(id));

        if (updateData != null) {
            if (updateData.getName() != null) {
                rename(entity, validName(updateData.getName()));
            }
            if (updateData.getSituation() != null)
                entity.setSituation(updateData.getSituation());
        }

        return repository.save(entity);
    }

    /**
     * {@code DELETE /department/{id}}. ADMIN only. Refused while a task is assigned to
     * the queue, whatever the task's status. Its members leave it, and tasks tagged
     * with its name keep the tag.
     */
    @Transactional
    public void deleteRow(UUID id) {
        currentUser.requireAdmin();
        logger.info("Deletando uma fila");

        var entity = repository.findById(id)
                .orElseThrow(() -> new DepartmentNotFoundException(id));

        long assigned = taskRepository.countByAssigneeDepartmentId(id);
        if (assigned > 0) {
            throw new ConflictException("A fila " + entity.getName() + " tem "
                    + (assigned == 1 ? "1 tarefa atribuída" : assigned + " tarefas atribuídas")
                    + " a ela. Mude a atribuição antes de excluir a fila.");
        }

        repository.delete(entity);
    }

    /** [name] as it will be stored; refuses what the database or the tags can't hold. */
    private static String validName(String name) {
        if (name == null || name.isBlank()) {
            throw new BusinessException("O campo nome não pode estar vazio");
        }
        String trimmed = name.trim();
        if (trimmed.length() > MAX_NAME_LENGTH) {
            throw new BusinessException(
                    "O nome da fila pode ter no máximo " + MAX_NAME_LENGTH + " caracteres.");
        }
        if (trimmed.contains(TAG_SEPARATOR)) {
            throw new BusinessException("O nome da fila não pode ter vírgula.");
        }
        return trimmed;
    }

    private static ConflictException duplicate(String name) {
        return new ConflictException("Já existe uma fila com o nome " + name);
    }

    private void rename(Department queue, String name) {
        String oldName = queue.getName();
        if (name.equals(oldName)) {
            return;
        }
        if (repository.existsByNameIgnoreCaseAndIdNot(name, queue.getId())) {
            throw duplicate(name);
        }
        renameTags(oldName, name);
        queue.setName(name);
    }

    /** Through the entities, so each task it changes gets its revision on the timeline. */
    private void renameTags(String oldName, String newName) {
        for (Task task : taskRepository.findByDepartmentContainingIgnoreCase(oldName)) {
            String tags = withTagRenamed(task.getDepartment(), oldName, newName);
            if (tags.equals(task.getDepartment())) {
                continue;
            }
            if (tags.length() > MAX_TAGS_LENGTH) {
                throw new BusinessException("O novo nome é longo demais para caber nas filas da tarefa \""
                        + task.getName() + "\".");
            }
            task.setDepartment(tags);
            taskRepository.save(task);
        }
    }

    /**
     * [raw] (e.g. {@code "Suporte,Analista"}) with the tag [oldName] as [newName]. Only
     * whole tags match, in any case. Returned untouched when none does.
     */
    static String withTagRenamed(String raw, String oldName, String newName) {
        boolean renamed = false;
        // A task tagged with both names keeps one
        Set<String> tags = new LinkedHashSet<>();
        for (String piece : raw.split(TAG_SEPARATOR)) {
            String tag = piece.trim();
            if (tag.equalsIgnoreCase(oldName)) {
                tags.add(newName);
                renamed = true;
            } else if (!tag.isEmpty()) {
                tags.add(tag);
            }
        }
        return renamed ? String.join(TAG_SEPARATOR, tags) : raw;
    }
}

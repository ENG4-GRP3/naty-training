package com.naty.training.models;

import java.io.Serializable;
import java.time.LocalDateTime;
import java.util.UUID;

import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;
import org.hibernate.envers.Audited;
import org.hibernate.envers.RelationTargetAuditMode;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;

@Entity
@Audited
@Table(name = "task")
public class Task implements Serializable {

    private static final long serialVersionUID = 1;

    @Id
    @Column(name = "idTask", nullable = false)
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "name", nullable = false, length = 100)
    private String name;

    @ManyToOne
    @JoinColumn(name = "id_business")
    @Audited(targetAuditMode = RelationTargetAuditMode.NOT_AUDITED)
    private Business business;

    @Column(name = "responsible")
    private String responsible;

    @Column(name = "step", nullable = false)
    private String step;

    @Column(name = "department", nullable = false)
    private String department;

    @Column(name = "createdAt", nullable = false, updatable = false)
    @CreationTimestamp
    private LocalDateTime createdAt;

    @Column(name = "completeAt")
    // @UpdateTimestamp
    private LocalDateTime completeAt;

    @Column(name = "status", nullable = false, length = 20)
    private String status;

    /**
     * {@code USER}, {@code QUEUE}, or null when the task is not assigned. Plain ids
     * rather than relations, so Envers diffs them without loading anyone. Set only by
     * {@code AssignmentService}; {@code PUT /task/{id}} leaves them alone.
     */
    @Column(name = "assignee_type", length = 10)
    private String assigneeType;

    @Column(name = "id_assignee_person")
    private UUID assigneePersonId;

    @Column(name = "id_assignee_department")
    private UUID assigneeDepartmentId;

    /** The person's or queue's name when it was assigned, so the timeline keeps it. */
    @Column(name = "assignee_name", length = 100)
    private String assigneeName;

    /**
     * The YouTube video shown before the quiz, as its canonical link, or null. Part of
     * the quiz: set only by {@code QuizService} and {@code TaskService.createTask};
     * {@code PUT /task/{id}} leaves it alone.
     */
    @Column(name = "quiz_video_url", length = 100)
    private String quizVideoUrl;

    @PrePersist
    protected void onCreate() {
        this.createdAt = LocalDateTime.now();
    }

    public UUID getId() {
        return id;
    }

    public void setId(UUID id) {
        this.id = id;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getResponsible() {
        return responsible;
    }

    public void setResponsible(String responsible) {
        this.responsible = responsible;
    }

    public Business getBusiness() {
        return business;
    }

    public void setBusiness(Business business) {
        this.business = business;
    }

    public String getStep() {
        return step;
    }

    public void setStep(String step) {
        this.step = step;
    }

    public String getDepartment() {
        return department;
    }

    public void setDepartment(String department) {
        this.department = department;
    }

    public LocalDateTime getCreatedAt() {
        return createdAt;
    }

    public void setCreatedAt(LocalDateTime createdAt) {
        this.createdAt = createdAt;
    }

    public LocalDateTime getCompleteAt() {
        return completeAt;
    }

    public void setCompleteAt(LocalDateTime completeAt) {
        this.completeAt = completeAt;
    }

    public String getStatus() {
        return status;
    }

    public void setStatus(String status) {
        this.status = status;
    }

    public String getAssigneeType() {
        return assigneeType;
    }

    public void setAssigneeType(String assigneeType) {
        this.assigneeType = assigneeType;
    }

    public UUID getAssigneePersonId() {
        return assigneePersonId;
    }

    public void setAssigneePersonId(UUID assigneePersonId) {
        this.assigneePersonId = assigneePersonId;
    }

    public UUID getAssigneeDepartmentId() {
        return assigneeDepartmentId;
    }

    public void setAssigneeDepartmentId(UUID assigneeDepartmentId) {
        this.assigneeDepartmentId = assigneeDepartmentId;
    }

    public String getAssigneeName() {
        return assigneeName;
    }

    public void setAssigneeName(String assigneeName) {
        this.assigneeName = assigneeName;
    }

    public String getQuizVideoUrl() {
        return quizVideoUrl;
    }

    public void setQuizVideoUrl(String quizVideoUrl) {
        this.quizVideoUrl = quizVideoUrl;
    }

    public Task(UUID id, String name, String responsible, Business business, String step, String department,
            LocalDateTime createdAt, LocalDateTime completeAt, String status) {
        this.id = id;
        this.name = name;
        this.responsible = responsible;
        this.business = business;
        this.step = step;
        this.department = department;
        this.createdAt = createdAt;
        this.completeAt = completeAt;
        this.status = status;
    }

    public Task() {
    }

    @Override
    public int hashCode() {
        final int prime = 31;
        int result = 1;
        result = prime * result + ((id == null) ? 0 : id.hashCode());
        result = prime * result + ((name == null) ? 0 : name.hashCode());
        result = prime * result + ((responsible == null) ? 0 : responsible.hashCode());
        result = prime * result + ((business == null) ? 0 : business.hashCode());
        result = prime * result + ((step == null) ? 0 : step.hashCode());
        result = prime * result + ((department == null) ? 0 : department.hashCode());
        result = prime * result + ((createdAt == null) ? 0 : createdAt.hashCode());
        result = prime * result + ((completeAt == null) ? 0 : completeAt.hashCode());
        result = prime * result + ((status == null) ? 0 : status.hashCode());
        return result;
    }

    @Override
    public boolean equals(Object obj) {
        if (this == obj)
            return true;
        if (obj == null)
            return false;
        if (getClass() != obj.getClass())
            return false;
        Task other = (Task) obj;
        if (id == null) {
            if (other.id != null)
                return false;
        } else if (!id.equals(other.id))
            return false;
        if (name == null) {
            if (other.name != null)
                return false;
        } else if (!name.equals(other.name))
            return false;
        if (responsible == null) {
            if (other.responsible != null)
                return false;
        } else if (!responsible.equals(other.responsible))
            return false;
        if (business == null) {
            if (other.business != null)
                return false;
        } else if (!business.equals(other.business))
            return false;
        if (step == null) {
            if (other.step != null)
                return false;
        } else if (!step.equals(other.step))
            return false;
        if (department == null) {
            if (other.department != null)
                return false;
        } else if (!department.equals(other.department))
            return false;
        if (createdAt == null) {
            if (other.createdAt != null)
                return false;
        } else if (!createdAt.equals(other.createdAt))
            return false;
        if (completeAt == null) {
            if (other.completeAt != null)
                return false;
        } else if (!completeAt.equals(other.completeAt))
            return false;
        if (status == null) {
            if (other.status != null)
                return false;
        } else if (!status.equals(other.status))
            return false;
        return true;
    }

}

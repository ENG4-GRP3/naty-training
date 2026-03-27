package com.naty.training.models;

import java.io.Serializable;
import java.time.LocalDate;
import java.util.UUID;

public class Task implements Serializable {

    private static final long serialVersionUID = 1;

    private UUID id;
    private String name;
    private String responsible;
    private String business;
    private String step;
    private String departament;
    private LocalDate createAt;
    private LocalDate completeAt;
    private String status;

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

    public String getBusiness() {
        return business;
    }

    public void setBusiness(String business) {
        this.business = business;
    }

    public String getStep() {
        return step;
    }

    public void setStep(String step) {
        this.step = step;
    }

    public String getDepartament() {
        return departament;
    }

    public void setDepartament(String departament) {
        this.departament = departament;
    }

    public LocalDate getCreateAt() {
        return createAt;
    }

    public void setCreateAt(LocalDate createAt) {
        this.createAt = createAt;
    }

    public LocalDate getCompleteAt() {
        return completeAt;
    }

    public void setCompleteAt(LocalDate completeAt) {
        this.completeAt = completeAt;
    }

    public String getStatus() {
        return status;
    }

    public void setStatus(String status) {
        this.status = status;
    }

    public Task(UUID id, String name, String responsible, String business, String step, String departament,
            LocalDate createAt, LocalDate completeAt, String status) {
        this.id = id;
        this.name = name;
        this.responsible = responsible;
        this.business = business;
        this.step = step;
        this.departament = departament;
        this.createAt = createAt;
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
        result = prime * result + ((departament == null) ? 0 : departament.hashCode());
        result = prime * result + ((createAt == null) ? 0 : createAt.hashCode());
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
        if (departament == null) {
            if (other.departament != null)
                return false;
        } else if (!departament.equals(other.departament))
            return false;
        if (createAt == null) {
            if (other.createAt != null)
                return false;
        } else if (!createAt.equals(other.createAt))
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

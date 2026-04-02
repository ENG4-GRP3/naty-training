package com.naty.training.models;

import java.io.Serializable;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "department")
public class Department implements Serializable {

    private static final long serialVersionUID = 1;

    @Id
    @Column(name = "idDepartment", nullable = false, columnDefinition = "INT")
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "name", nullable = false, length = 100, columnDefinition = "VARCHAR(100)")
    private String name;

    @Column(name = "situation", nullable = false, columnDefinition = "ENUM('agendado', 'pendente', 'concluido', 'cancelado')")
    private String situation;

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

    public String getSituation() {
        return situation;
    }

    public void setSituation(String situation) {
        this.situation = situation;
    }

    public Department(UUID id, String name, String situation) {
        this.id = id;
        this.name = name;
        this.situation = situation;
    }

    public Department() {
    }

    @Override
    public int hashCode() {
        final int prime = 31;
        int result = 1;
        result = prime * result + ((id == null) ? 0 : id.hashCode());
        result = prime * result + ((name == null) ? 0 : name.hashCode());
        result = prime * result + ((situation == null) ? 0 : situation.hashCode());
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
        Department other = (Department) obj;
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
        if (situation == null) {
            if (other.situation != null)
                return false;
        } else if (!situation.equals(other.situation))
            return false;
        return true;
    }

}

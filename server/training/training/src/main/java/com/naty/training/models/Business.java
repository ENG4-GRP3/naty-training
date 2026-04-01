package com.naty.training.models;

import java.io.Serializable;
import java.time.LocalDateTime;
import java.util.UUID;

import org.hibernate.annotations.CreationTimestamp;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;

@Entity
@Table(name = "business")
public class Business implements Serializable {

    private static final long serialVersionUID = 1;

    @Id
    @Column(name = "idBusiness", nullable = false, unique = true, columnDefinition = "INT")
    @GeneratedValue(strategy = GenerationType.AUTO)
    private UUID id;

    @Column(name = "name", nullable = false, length = 100, columnDefinition = "VARCHAR(100)")
    private String name;

    @Column(name = "CNPJ", nullable = false, unique = true, length = 14, columnDefinition = "VARCHAR(14)")
    private int cnpj;

    @Column(name = "CEP", unique = true, length = 200, columnDefinition = "VARCHAR(200)")
    private int cep;

    @Column(name = "address")
    private String address;

    @Column(name = "createdAt", nullable = false, updatable = false, columnDefinition = "DATETIME")
    @CreationTimestamp
    private LocalDateTime createdAt;

    @Column(name = "situation", nullable = false, columnDefinition = "ENUM('ativo', 'pendente', 'concluido', 'desativado')")
    private String situation;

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

    public int getCnpj() {
        return cnpj;
    }

    public void setCnpj(int cnpj) {
        this.cnpj = cnpj;
    }

    public int getCep() {
        return cep;
    }

    public void setCep(int cep) {
        this.cep = cep;
    }

    public String getAddress() {
        return address;
    }

    public void setAddress(String address) {
        this.address = address;
    }

    public LocalDateTime getCreatedAt() {
        return createdAt;
    }

    public void setCreatedAt(LocalDateTime createdAt) {
        this.createdAt = createdAt;
    }

    public String getSituation() {
        return situation;
    }

    public void setSituation(String situation) {
        this.situation = situation;
    }

    public Business(UUID id, String name, int cnpj, int cep, String address, LocalDateTime createdAt, String active) {
        this.id = id;
        this.name = name;
        this.cnpj = cnpj;
        this.cep = cep;
        this.address = address;
        this.createdAt = createdAt;
        this.situation = active;
    }

    public Business() {
    }

    @Override
    public int hashCode() {
        final int prime = 31;
        int result = 1;
        result = prime * result + ((id == null) ? 0 : id.hashCode());
        result = prime * result + ((name == null) ? 0 : name.hashCode());
        result = prime * result + cnpj;
        result = prime * result + cep;
        result = prime * result + ((address == null) ? 0 : address.hashCode());
        result = prime * result + ((createdAt == null) ? 0 : createdAt.hashCode());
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
        Business other = (Business) obj;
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
        if (cnpj != other.cnpj)
            return false;
        if (cep != other.cep)
            return false;
        if (address == null) {
            if (other.address != null)
                return false;
        } else if (!address.equals(other.address))
            return false;
        if (createdAt == null) {
            if (other.createdAt != null)
                return false;
        } else if (!createdAt.equals(other.createdAt))
            return false;
        if (situation == null) {
            if (other.situation != null)
                return false;
        } else if (!situation.equals(other.situation))
            return false;
        return true;
    }

}

package com.naty.training.models.audit;

import java.util.Date;

import org.hibernate.envers.RevisionEntity;
import org.hibernate.envers.RevisionNumber;
import org.hibernate.envers.RevisionTimestamp;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.SequenceGenerator;
import jakarta.persistence.Table;
import jakarta.persistence.Transient;

/**
 * Custom Envers revision entity. Each audited change (insert/update/delete on an
 * {@code @Audited} entity such as {@link com.naty.training.models.Task}) creates one
 * row here, carrying <em>who</em> ({@code username}, populated by
 * {@link AuditRevisionListener} from the JWT security context) and <em>when</em>
 * ({@code revtstmp}). Combined with the per-entity {@code *_aud} snapshot this gives
 * the "Timeline of Deployment".
 *
 * <p>Column layout mirrors Envers' {@code DefaultRevisionEntity} (rev/revtstmp) so the
 * hand-written V15 Flyway DDL matches what Hibernate Envers expects.
 */
@Entity
@Table(name = "revinfo")
@RevisionEntity(AuditRevisionListener.class)
public class AuditRevisionEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.SEQUENCE, generator = "revinfo_seq_gen")
    @SequenceGenerator(name = "revinfo_seq_gen", sequenceName = "revinfo_seq", allocationSize = 1)
    @RevisionNumber
    @Column(name = "rev")
    private int id;

    @RevisionTimestamp
    @Column(name = "revtstmp")
    private long timestamp;

    @Column(name = "username", length = 255)
    private String username;

    public int getId() {
        return id;
    }

    public void setId(int id) {
        this.id = id;
    }

    public long getTimestamp() {
        return timestamp;
    }

    public void setTimestamp(long timestamp) {
        this.timestamp = timestamp;
    }

    @Transient
    public Date getRevisionDate() {
        return new Date(timestamp);
    }

    public String getUsername() {
        return username;
    }

    public void setUsername(String username) {
        this.username = username;
    }

    @Override
    public int hashCode() {
        final int prime = 31;
        int result = 1;
        result = prime * result + id;
        result = prime * result + (int) (timestamp ^ (timestamp >>> 32));
        return result;
    }

    @Override
    public boolean equals(Object obj) {
        if (this == obj)
            return true;
        if (obj == null || getClass() != obj.getClass())
            return false;
        AuditRevisionEntity other = (AuditRevisionEntity) obj;
        return id == other.id && timestamp == other.timestamp;
    }
}

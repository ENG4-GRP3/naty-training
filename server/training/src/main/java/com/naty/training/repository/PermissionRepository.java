package com.naty.training.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.naty.training.models.Permission;

@Repository
public interface PermissionRepository
        extends JpaRepository<Permission, Long> {

    Permission findByDescription(String description);

}

package com.naty.training.repository;

import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.naty.training.models.Department;

@Repository
public interface DepartmentRepository extends JpaRepository<Department, UUID> {

    boolean existsByNameIgnoreCase(String name);

    /** Whether a queue other than this one has the name. */
    boolean existsByNameIgnoreCaseAndIdNot(String name, UUID id);
}

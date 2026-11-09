package com.naty.training.repository;

import java.util.List;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.naty.training.models.User;

@Repository
public interface UserRepository extends JpaRepository<User, UUID> {

    User findByEmail(String email);

    /** The people in a queue. */
    @Query("SELECT DISTINCT p FROM User p JOIN p.departments d WHERE d.id = :departmentId")
    List<User> findByDepartmentId(@Param("departmentId") UUID departmentId);
}

package com.awas.awasbharatsetu.repositories;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;
import com.awas.awasbharatsetu.model.FloorMaterial;
// ----------- FloorMaterial Repository -----------
@Repository
public interface FloorMaterialRepository extends MongoRepository<FloorMaterial, String> {
}
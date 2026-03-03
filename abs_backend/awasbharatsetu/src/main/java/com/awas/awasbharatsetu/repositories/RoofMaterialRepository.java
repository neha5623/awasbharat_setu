package com.awas.awasbharatsetu.repositories;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;
import com.awas.awasbharatsetu.model.RoofMaterial;
// ----------- RoofMaterial Repository -----------
@Repository
public interface RoofMaterialRepository extends MongoRepository<RoofMaterial, String> {
}
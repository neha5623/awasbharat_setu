package com.awas.awasbharatsetu.repositories;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;
import com.awas.awasbharatsetu.model.WallMaterial;
// ----------- WallMaterial Repository -----------
@Repository
public interface WallMaterialRepository extends MongoRepository<WallMaterial, String> {
}
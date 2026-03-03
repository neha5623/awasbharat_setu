package com.awas.awasbharatsetu.repositories;
import org.springframework.stereotype.Repository;
import org.springframework.data.mongodb.repository.MongoRepository;
import java.util.List;
import org.springframework.data.mongodb.repository.Query;
import com.awas.awasbharatsetu.model.Setback;
// ----------- Setback Repository -----------
@Repository
public interface SetbackRepository extends MongoRepository<Setback, String> {

    @Query("{ 'state': ?0, "
            + "'buildingType': ?1, "
            + "'plotAreaMin': { $lte: ?2 }, "
            + "'plotAreaMax': { $gte: ?2 }, "
            + "'minHeight': { $lte: ?3 }, "
            + "'maxHeight': { $gte: ?3 } }")
    List<Setback> findMatchingSetback(
            String state,
            String buildingType,
            Double plotArea,
            Double buildingHeight
    );
}
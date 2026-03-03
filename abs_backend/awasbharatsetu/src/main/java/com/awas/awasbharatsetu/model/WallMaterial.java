package com.awas.awasbharatsetu.model;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;
import lombok.Data;
@Data
// ----------------- 3. WallMaterial -----------------
@Document(collection = "wallmaterial")
public class WallMaterial {

    @Id
    private String id;

    private String state;
    private String district;
    private String dominantSoilGeology;
    private String predominantConstructionMaterial;
    private String basisAssumption;

    // Getters and Setters
    // ...
}
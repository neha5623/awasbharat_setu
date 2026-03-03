package com.awas.awasbharatsetu.model;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;
import lombok.Data;

@Data

// ----------------- 4. FloorMaterial -----------------
@Document(collection = "floormaterial")
public class FloorMaterial {

    @Id
    private String id;

    private String state;
    private String district;
    private String dominantSoilGeology;
    private String predominantFlooringMaterial;
    private String basisAssumption;

    // Getters and Setters
    // ...
}
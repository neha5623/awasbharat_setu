package com.awas.awasbharatsetu.model;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;
import lombok.Data;

@Data

// ----------------- 2. RoofMaterial -----------------
@Document(collection = "roofmaterial")
public class RoofMaterial {

    @Id
    private String id;

    private String state;
    private String district;
    private String climateTerrain;
    private String roofForm;
    private String predominantRoofMaterial;
    private String reason;

    // Getters and Setters
    // ...
}
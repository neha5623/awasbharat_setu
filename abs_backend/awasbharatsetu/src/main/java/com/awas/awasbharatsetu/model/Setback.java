package com.awas.awasbharatsetu.model;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;
import lombok.Data;

@Data

// ----------------- 1. Setback -----------------
@Document(collection = "setback")
public class Setback {

    @Id
    private String id;

    private String state;
    private String buildingType;
    private Double plotAreaMin;
    private Double plotAreaMax;
    private Double minHeight;
    private Double maxHeight;
    private Double minRoadWidth;
    private Double maxRoadWidth;
    private Double minFrontSetback;
    private Double minRearSetback;
    private Double minSide1Setback;
    private Double minSide2Setback;
    private String proof;

    // Getters and Setters
    // ...
}
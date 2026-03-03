package com.awas.awasbharatsetu.service;

import com.awas.awasbharatsetu.model.Setback;
import com.awas.awasbharatsetu.repositories.SetbackRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.stream.Collectors;

@Service
public class SetbackService {

    @Autowired
    private SetbackRepository setbackRepository;

    // Fetch all setbacks
    public List<Setback> getAllSetbacks() {
        return setbackRepository.findAll();
    }

    // Fetch by ID
    public Setback getSetbackById(String id) {
        return setbackRepository.findById(id).orElse(null);
    }

    // Save or update setback
    public Setback saveSetback(Setback setback) {
        return setbackRepository.save(setback);
    }

    // Delete setback
    public void deleteSetback(String id) {
        setbackRepository.deleteById(id);
    }

    // Count
    public long count() {
        return setbackRepository.count();
    }

    // ------------ Business Logic Methods ------------

    // Road width calculation based on road type
   private double calculateRoadWidth(String roadType) {

    if (roadType == null) return 6.0; // default LOCAL

    switch (roadType.toUpperCase()) {
        case "NH":
            return 12.0;
        case "SH":
            return 9.0;
        case "LOCAL":
        default:
            return 6.0;
    }
}

    // Filter setbacks based on state, buildingType, plotArea and roadWidth
    // updated signature per business requirement: floors before roadType
    public List<Setback> getApplicableSetbacks(
            String state,
            String buildingType,
            Double plotAreaSqM,
            Integer floors,
            String roadType) {

        // 1️⃣ Calculate building height
        double buildingHeight = floors * 3.0;

        // 2️⃣ Fetch plot-area + height matching records from repository
        List<Setback> filtered =
                setbackRepository.findMatchingSetback(state, buildingType, plotAreaSqM, buildingHeight);

        // 3️⃣ Convert roadType → actual road width (meters)
        double roadWidth = calculateRoadWidth(roadType);

        // 4️⃣ Final filtering: only enforce road width (height already handled by repo)
        return filtered.stream()
                .filter(s ->
                        s.getMinRoadWidth() <= roadWidth &&
                        roadWidth <= s.getMaxRoadWidth()
                )
                .toList();
    }
}
package com.awas.awasbharatsetu.controller;
import com.awas.awasbharatsetu.model.Setback;

import com.awas.awasbharatsetu.service.SetbackService;

import org.springframework.web.bind.annotation.*;
import org.springframework.beans.factory.annotation.Autowired;


import java.util.List;


// ----------- Setback Controller -----------
@RestController
@RequestMapping("/api/setbacks")
public class SetbackController {

   
    @Autowired
    private SetbackService setbackService;

    @GetMapping("/filter")
    public List<Setback> getFilteredSetbacks(
            @RequestParam String state,
            @RequestParam String buildingType,
            @RequestParam Double plotArea,
            @RequestParam Integer floors,
            @RequestParam String roadType
    ) {
        // pass floors then roadType to match service signature
        return setbackService.getApplicableSetbacks(state, buildingType, plotArea, floors, roadType);
    }
}
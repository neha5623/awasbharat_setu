package com.awas.awasbharatsetu.controller;


import com.awas.awasbharatsetu.model.RoofMaterial;
import com.awas.awasbharatsetu.repositories.RoofMaterialRepository;

import org.springframework.web.bind.annotation.*;
import org.springframework.beans.factory.annotation.Autowired;
import java.util.List;
import java.util.Optional;
// RoofMaterial Controller
@RestController
@RequestMapping("/api/roofmaterials")
public class RoofMaterialController {

    @Autowired
    private RoofMaterialRepository repository;

    @GetMapping
    public List<RoofMaterial> getAll() { return repository.findAll(); }

    @GetMapping("/{id}")
    public Optional<RoofMaterial> getById(@PathVariable String id) { return repository.findById(id); }

    @PostMapping
    public RoofMaterial create(@RequestBody RoofMaterial rm) { return repository.save(rm); }

    @PutMapping("/{id}")
    public RoofMaterial update(@PathVariable String id, @RequestBody RoofMaterial rm) {
        rm.setId(id); return repository.save(rm);
    }

    @DeleteMapping("/{id}")
    public void delete(@PathVariable String id) { repository.deleteById(id); }
}
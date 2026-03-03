package com.awas.awasbharatsetu.controller;
import com.awas.awasbharatsetu.model.FloorMaterial;
import com.awas.awasbharatsetu.repositories.FloorMaterialRepository;
import org.springframework.web.bind.annotation.*;
import org.springframework.beans.factory.annotation.Autowired;
import java.util.List;
import java.util.Optional;
// FloorMaterial Controller
@RestController
@RequestMapping("/api/floormaterials")
public class FloorMaterialController {

    @Autowired
    private FloorMaterialRepository repository;

    @GetMapping
    public List<FloorMaterial> getAll() { return repository.findAll(); }

    @GetMapping("/{id}")
    public Optional<FloorMaterial> getById(@PathVariable String id) { return repository.findById(id); }

    @PostMapping
    public FloorMaterial create(@RequestBody FloorMaterial fm) { return repository.save(fm); }

    @PutMapping("/{id}")
    public FloorMaterial update(@PathVariable String id, @RequestBody FloorMaterial fm) {
        fm.setId(id); return repository.save(fm);
    }

    @DeleteMapping("/{id}")
    public void delete(@PathVariable String id) { repository.deleteById(id); }
}
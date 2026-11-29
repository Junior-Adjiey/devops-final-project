package com.devops.taskmanagement.service;

import com.devops.taskmanagement.entity.Task;
import com.devops.taskmanagement.enums.TaskStatus;
import com.devops.taskmanagement.repository.TaskRepository;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class TaskServiceTest {

    @Test
    void shouldReturnAllTasks() {

        // Arrange : préparer le test
        TaskRepository repository = mock(TaskRepository.class);
        TaskService service = new TaskService(repository);

        Task task1 = new Task();
        Task task2 = new Task();

        when(repository.findAll())
                .thenReturn(List.of(task1, task2));

        // Act : exécuter la méthode
        List<Task> result = service.getAllTasks();

        // Assert : vérifier le résultat
        assertEquals(2, result.size());
    }

    @Test
    void shouldCreateTask() {
        // Arrange
        TaskRepository repository = mock(TaskRepository.class);
        TaskService service = new TaskService(repository);

        Task task = new Task();

        when(repository.save(task)).thenReturn(task);

        // Act
        Task result = service.createTask(task);

        // Assert
        assertEquals(task, result);

        verify(repository).save(task);
    }

    @Test
    void shouldReturnTaskById() {
        // Arrange
        TaskRepository repository = mock(TaskRepository.class);
        TaskService service = new TaskService(repository);

        Long taskId = 1L;
        Task task = new Task();

        when(repository.findById(taskId))
                .thenReturn(Optional.of(task));

        // Act
        Task result = service.getTaskById(taskId);

        // Assert
        assertSame(task, result);
        verify(repository).findById(taskId);
    }

    @Test
    void shouldThrowNotFoundWhenTaskDoesNotExist() {
        // Arrange
        TaskRepository repository = mock(TaskRepository.class);
        TaskService service = new TaskService(repository);

        Long taskId = 99L;

        when(repository.findById(taskId))
                .thenReturn(Optional.empty());

        // Act
        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.getTaskById(taskId)
        );

        // Assert
        assertEquals(HttpStatus.NOT_FOUND, exception.getStatusCode());
        verify(repository).findById(taskId);
    }

    @Test
    void shouldUpdateTask() {
        // Arrange
        TaskRepository repository = mock(TaskRepository.class);
        TaskService service = new TaskService(repository);

        Long taskId = 1L;

        Task existingTask = new Task();
        existingTask.setTitle("Ancien titre");
        existingTask.setDescription("Ancienne description");
        existingTask.setStatus(TaskStatus.TODO);

        Task updatedTask = new Task();
        updatedTask.setTitle("Nouveau titre");
        updatedTask.setDescription("Nouvelle description");
        updatedTask.setStatus(TaskStatus.DONE);

        when(repository.findById(taskId))
                .thenReturn(Optional.of(existingTask));

        when(repository.save(existingTask))
                .thenReturn(existingTask);

        // Act
        Task result = service.updateTask(taskId, updatedTask);

        // Assert
        assertEquals("Nouveau titre", result.getTitle());
        assertEquals("Nouvelle description", result.getDescription());
        assertEquals(TaskStatus.DONE, result.getStatus());

        verify(repository).findById(taskId);
        verify(repository).save(existingTask);
    }

    @Test
    void shouldThrowNotFoundWhenUpdatingNonExistingTask() {
        // Arrange
        TaskRepository repository = mock(TaskRepository.class);
        TaskService service = new TaskService(repository);

        Long taskId = 99L;
        Task updatedTask = new Task();
        updatedTask.setTitle("Nouveau titre");

        when(repository.findById(taskId))
                .thenReturn(Optional.empty());

        // Act
        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.updateTask(taskId, updatedTask)
        );

        // Assert
        assertEquals(HttpStatus.NOT_FOUND, exception.getStatusCode());

        verify(repository).findById(taskId);
        verify(repository, never()).save(any(Task.class));
    }

    @Test
    void shouldDeleteTask() {
        // Arrange
        TaskRepository repository = mock(TaskRepository.class);
        TaskService service = new TaskService(repository);

        Long taskId = 1L;
        Task task = new Task();

        when(repository.findById(taskId))
                .thenReturn(Optional.of(task));

        // Act
        service.deleteTask(taskId);

        // Assert
        verify(repository).findById(taskId);
        verify(repository).delete(task);
    }

    @Test
    void shouldThrowNotFoundWhenDeletingNonExistingTask() {
        // Arrange
        TaskRepository repository = mock(TaskRepository.class);
        TaskService service = new TaskService(repository);

        Long taskId = 99L;

        when(repository.findById(taskId))
                .thenReturn(Optional.empty());

        // Act
        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.deleteTask(taskId)
        );

        // Assert
        verify(repository).findById(taskId);
        verify(repository, never()).delete(any(Task.class));
        assertEquals(HttpStatus.NOT_FOUND, exception.getStatusCode());
    }

    @Test
    void shouldReturnEmptyListWhenNoTasksExist() {
        // Arrange
        TaskRepository repository = mock(TaskRepository.class);
        TaskService service = new TaskService(repository);

        when(repository.findAll()).thenReturn(List.of());

        // Act
        List<Task> result = service.getAllTasks();

        // Assert
        assertTrue(result.isEmpty());
        verify(repository).findAll();
    }
}

//
//  ContentView.swift
//  s12_e1
//
//  Created by Alumno on 25/06/26.
//

import SwiftUI

import FirebaseCore
import FirebaseFirestore
import FirebaseAuth


struct Order: Identifiable {
    let id = UUID()
    var customer: String
    var sugars: Int
    var isToGo: Bool
}

struct ContentView: View {
    @State private var isUserLoggedIn: Bool = false
    
    var body: some View {
        Group {
            if isUserLoggedIn {
                MainMenuView(isUserLoggedIn: $isUserLoggedIn)
            } else {
                AuthContentView(isUserLoggedIn: $isUserLoggedIn)
            }
        }
        .onAppear {
            //VERIFICACION
            Auth.auth().addStateDidChangeListener { auth, user in
                if user != nil {
                    isUserLoggedIn = true
                } else {
                    isUserLoggedIn = false
                }
            }
        }
    }
}

struct AuthContentView: View {
    @Binding var isUserLoggedIn: Bool //Recibir el estado de la vista raíz
    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage = ""
    @State private var showError = false

    func login() {
        Auth.auth().signIn(withEmail: email, password: password) { (result, error) in
            DispatchQueue.main.async {
                if let error = error {
                    print("Inicio Fallido: \(error.localizedDescription)")
                    errorMessage = error.localizedDescription
                    showError = true
                } else {
                    print("Inicio exitoso")
                    isUserLoggedIn = true
                }
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Cafetería Login")
                .font(.largeTitle)
                .bold()
                .padding(.bottom, 20)
            
            TextField("Email", text: $email)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.subheadline)
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .frame(width: 280)
                
            SecureField("Password", text: $password)
                .font(.subheadline)
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .frame(width: 280)
            
            Button(action: { login() }) {
                Text("Sign in")
                    .padding()
                    .font(.headline)
                    .frame(maxWidth: 200)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    .padding(.horizontal, 40)
            }
        }
        .padding()
        .alert("Error de Inicio", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
}

struct MainMenuView: View {
    @Binding var isUserLoggedIn: Bool
    
    @State private var path = NavigationPath()
    
    var body: some View {
        NavigationStack(path: $path){
            HStack(spacing: 100){
                Button(action: {path.append(Destination1.MoreMapView)}, label: {
                    VStack{
                        Image(systemName: "tree")
                            .font(.system(size: 40))
                        Text("Mapa")
                            .font(.subheadline.weight(.light))
                    }
                })
                .navigationDestination(for: Destination1.self){ destination1 in
                    MoreMapView()
                }
                Button(action: {path.append(Destination2.CoffeeManagerView)}, label: {
                    VStack{
                        Image(systemName: "clock.badge.exclamationmark")
                            .font(.system(size: 40))
                        Text("Pedidos")
                            .font(.subheadline.weight(.light))
                    }
                })
                .navigationDestination(for: Destination2.self){ destination2 in
                    CoffeeManagerView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar Sesión") {
                        try? Auth.auth().signOut()
                    }
                }
            }
        }
    }
}

struct CoffeeManagerView: View {
    @Binding var isUserLoggedIn: Bool
    
    //Inicializador auxiliar para el Preview individual
    init(isUserLoggedIn: Binding<Bool> = .constant(true)) {
        self._isUserLoggedIn = isUserLoggedIn
    }
    
    @State private var orders = [
        Order(customer: "Juan", sugars: 2, isToGo: true),
        Order(customer: "Elena", sugars: 0, isToGo: false),
        Order(customer: "", sugars: 1, isToGo: true)
    ]
    
    @State private var showingDeleteConfirm = false
    @State private var showingErrorAlert = false
    @State private var selectedOrder: Order?
    
    @State private var newCustomer: String = ""
    @State private var newSugars: Int = 0
    @State private var newIsToGo: Bool = false
    
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            VStack {
                Form {
                    Section("Nuevo Pedido") {
                        TextField("Nombre del cliente", text: $newCustomer)
                        Stepper("\(newSugars) bolsitas de azúcar", value: $newSugars, in: 0...5)
                        Toggle("Para llevar", isOn: $newIsToGo)
                        
                        Button("Agregar pedido") {
                            let newOrder = Order(customer: newCustomer, sugars: newSugars, isToGo: newIsToGo)
                            orders.append(newOrder)
                            newCustomer = ""
                            newSugars = 0
                            newIsToGo = false
                        }
                    }
                }
                .frame(height: 250)
                .scrollDisabled(true)
                
                //Lista de pedidos
                List {
                    ForEach(orders) { order in
                        VStack(alignment: .leading) {
                            Text(order.customer.isEmpty ? "Sin nombre" : order.customer)
                                .font(.headline)
                            Text("\(order.sugars) bolsitas de azúcar - \(order.isToGo ? "Llevar" : "Local")")
                                .font(.subheadline)
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                if order.customer.isEmpty {
                                    showingErrorAlert = true
                                } else {
                                    completeOrder(order)
                                }
                            } label: {
                                Label("Completar", systemImage: "checkmark")
                            }
                            .tint(.green)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                selectedOrder = order
                                showingDeleteConfirm = true
                            } label: {
                                Label("Eliminar", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar Sesión") {
                        try? Auth.auth().signOut()
                    }
                }
            }
            
            //.confirmationDialog para eliminar
            .confirmationDialog("¿Eliminar pedido permanentemente?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    if let orderToDelete = selectedOrder {
                        orders.removeAll { $0.id == orderToDelete.id }
                    }
                }
                Button("Cancelar", role: .cancel) {
                    selectedOrder = nil
                }
            }
            
            //.alert para validación de nombres vacíos
            .alert("Error de pedido", isPresented: $showingErrorAlert) {
                Button("Entendido", role: .cancel) { }
            } message: {
                Text("El cliente debe tener un nombre para completar el pedido.")
            }
        }
    }
    
    //Limpiar
    private func completeOrder(_ order: Order) {
        orders.removeAll { $0.id == order.id }
    }
}

struct MoreMapView: View {
    var body: some View {
        Text("MoreMapView")
    }
}

enum Destination1 {
    case MoreMapView
}

enum Destination2 {
    case CoffeeManagerView
}

#Preview {
    CoffeeManagerView()
}
